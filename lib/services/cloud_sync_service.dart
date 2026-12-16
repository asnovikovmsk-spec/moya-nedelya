import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'backup_service.dart';

const _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
const _supabasePublishableKey = String.fromEnvironment(
  'SUPABASE_PUBLISHABLE_KEY',
);
const _webAppUrl = String.fromEnvironment('APP_URL');

enum CloudSyncPhase {
  disabled,
  signedOut,
  sendingLink,
  waitingForLink,
  syncing,
  synced,
  offline,
  error,
}

class CloudSyncStatus {
  const CloudSyncStatus(this.phase, this.message);

  final CloudSyncPhase phase;
  final String message;
}

class CloudAuthSnapshot {
  const CloudAuthSnapshot({required this.signedIn, this.email});

  final bool signedIn;
  final String? email;
}

abstract interface class CloudSyncService {
  bool get configured;
  bool get signedIn;
  String? get userEmail;
  ValueListenable<CloudSyncStatus> get status;
  Stream<CloudAuthSnapshot> get authChanges;
  Stream<PlannerBackup> get remoteBackups;

  Future<void> sendMagicLink(String email);
  Future<PlannerBackup?> pull();
  Future<void> push(PlannerBackup backup);
  Future<void> signOut();
  void dispose();
}

class NoopCloudSyncService implements CloudSyncService {
  NoopCloudSyncService()
    : _status = ValueNotifier<CloudSyncStatus>(
        const CloudSyncStatus(
          CloudSyncPhase.disabled,
          'Облачная синхронизация пока не настроена',
        ),
      );

  final ValueNotifier<CloudSyncStatus> _status;

  @override
  bool get configured => false;

  @override
  bool get signedIn => false;

  @override
  String? get userEmail => null;

  @override
  ValueListenable<CloudSyncStatus> get status => _status;

  @override
  Stream<CloudAuthSnapshot> get authChanges => const Stream.empty();

  @override
  Stream<PlannerBackup> get remoteBackups => const Stream.empty();

  @override
  Future<void> sendMagicLink(String email) async {}

  @override
  Future<PlannerBackup?> pull() async => null;

  @override
  Future<void> push(PlannerBackup backup) async {}

  @override
  Future<void> signOut() async {}

  @override
  void dispose() => _status.dispose();
}

Future<CloudSyncService> initializeCloudSyncService() async {
  if (_supabaseUrl.isEmpty || _supabasePublishableKey.isEmpty) {
    return NoopCloudSyncService();
  }
  try {
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabasePublishableKey,
      authOptions: const FlutterAuthClientOptions(
        authFlowType: AuthFlowType.pkce,
      ),
    );
    return SupabaseCloudSyncService(Supabase.instance.client);
  } on Object {
    return NoopCloudSyncService();
  }
}

class SupabaseCloudSyncService implements CloudSyncService {
  SupabaseCloudSyncService(this._client)
    : _status = ValueNotifier<CloudSyncStatus>(
        CloudSyncStatus(
          _client.auth.currentUser == null
              ? CloudSyncPhase.signedOut
              : CloudSyncPhase.synced,
          _client.auth.currentUser == null
              ? 'Войдите, чтобы синхронизировать устройства'
              : 'Облако подключено',
        ),
      ) {
    _authSubscription = _client.auth.onAuthStateChange.listen(_onAuthState);
    if (signedIn) _watchRemote();
  }

  static const _table = 'planner_snapshots';
  final SupabaseClient _client;
  final ValueNotifier<CloudSyncStatus> _status;
  final StreamController<PlannerBackup> _remoteController =
      StreamController<PlannerBackup>.broadcast();
  StreamSubscription<AuthState>? _authSubscription;
  StreamSubscription<List<Map<String, dynamic>>>? _remoteSubscription;
  bool _pushing = false;
  PlannerBackup? _queuedBackup;

  @override
  bool get configured => true;

  @override
  bool get signedIn => _client.auth.currentUser != null;

  @override
  String? get userEmail => _client.auth.currentUser?.email;

  @override
  ValueListenable<CloudSyncStatus> get status => _status;

  @override
  Stream<CloudAuthSnapshot> get authChanges =>
      _client.auth.onAuthStateChange.map(
        (state) => CloudAuthSnapshot(
          signedIn: state.session?.user != null,
          email: state.session?.user.email,
        ),
      );

  @override
  Stream<PlannerBackup> get remoteBackups => _remoteController.stream;

  @override
  Future<void> sendMagicLink(String email) async {
    final normalized = email.trim().toLowerCase();
    if (normalized.isEmpty || !normalized.contains('@')) {
      throw const FormatException('Введите корректный адрес электронной почты');
    }
    _setStatus(CloudSyncPhase.sendingLink, 'Отправляем безопасную ссылку…');
    try {
      final redirect = kIsWeb
          ? (_webAppUrl.isEmpty ? Uri.base.origin : _webAppUrl)
          : 'ru.weeklyplanner.weekly_task_manager://login-callback/';
      await _client.auth.signInWithOtp(
        email: normalized,
        emailRedirectTo: redirect,
        shouldCreateUser: true,
      );
      _setStatus(
        CloudSyncPhase.waitingForLink,
        'Письмо отправлено. Откройте ссылку на этом устройстве.',
      );
    } on Object {
      _setStatus(
        CloudSyncPhase.error,
        'Не удалось отправить письмо. Проверьте адрес и подключение.',
      );
      rethrow;
    }
  }

  @override
  Future<PlannerBackup?> pull() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    _setStatus(CloudSyncPhase.syncing, 'Получаем свежие данные…');
    try {
      final row = await _client
          .from(_table)
          .select('payload')
          .eq('user_id', user.id)
          .maybeSingle();
      if (row == null) {
        _setStatus(CloudSyncPhase.synced, 'Облако готово к первой копии');
        return null;
      }
      final backup = _decodePayload(row['payload']);
      _setStatus(CloudSyncPhase.synced, 'Данные синхронизированы');
      return backup;
    } on Object {
      _setStatus(
        CloudSyncPhase.offline,
        'Работаем локально — облако временно недоступно',
      );
      return null;
    }
  }

  @override
  Future<void> push(PlannerBackup backup) async {
    if (!signedIn) return;
    _queuedBackup = backup;
    if (_pushing) return;
    _pushing = true;
    try {
      while (_queuedBackup != null && signedIn) {
        final next = _queuedBackup!;
        _queuedBackup = null;
        _setStatus(CloudSyncPhase.syncing, 'Сохраняем изменения…');
        final user = _client.auth.currentUser!;
        await _client.from(_table).upsert({
          'user_id': user.id,
          'payload': jsonDecode(const BackupService().encode(next)),
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        }, onConflict: 'user_id');
        _setStatus(CloudSyncPhase.synced, 'Все изменения сохранены');
      }
    } on Object {
      _queuedBackup ??= backup;
      _setStatus(
        CloudSyncPhase.offline,
        'Изменения сохранены на устройстве и ждут подключения',
      );
    } finally {
      _pushing = false;
    }
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
    _queuedBackup = null;
    _setStatus(
      CloudSyncPhase.signedOut,
      'Локальные данные сохранены. Облако отключено.',
    );
  }

  void _onAuthState(AuthState state) {
    if (state.session?.user == null) {
      _remoteSubscription?.cancel();
      _remoteSubscription = null;
      _setStatus(
        CloudSyncPhase.signedOut,
        'Войдите, чтобы синхронизировать устройства',
      );
      return;
    }
    _setStatus(CloudSyncPhase.syncing, 'Подключаем облако…');
    _watchRemote();
  }

  void _watchRemote() {
    final user = _client.auth.currentUser;
    if (user == null || _remoteSubscription != null) return;
    _remoteSubscription = _client
        .from(_table)
        .stream(primaryKey: const ['user_id'])
        .eq('user_id', user.id)
        .listen(
          (rows) {
            if (rows.isEmpty) return;
            try {
              _remoteController.add(_decodePayload(rows.first['payload']));
              _setStatus(CloudSyncPhase.synced, 'Данные синхронизированы');
            } on Object {
              _setStatus(
                CloudSyncPhase.error,
                'Получена повреждённая облачная копия',
              );
            }
          },
          onError: (_) => _setStatus(
            CloudSyncPhase.offline,
            'Онлайн-обновления временно недоступны',
          ),
        );
  }

  PlannerBackup _decodePayload(Object? payload) {
    final encoded = jsonEncode(payload);
    return const BackupService().decode(encoded);
  }

  void _setStatus(CloudSyncPhase phase, String message) {
    _status.value = CloudSyncStatus(phase, message);
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _remoteSubscription?.cancel();
    _remoteController.close();
    _status.dispose();
  }
}
