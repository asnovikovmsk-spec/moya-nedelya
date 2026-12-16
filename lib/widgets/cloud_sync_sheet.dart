import 'package:flutter/material.dart';

import '../design/planner_design.dart';
import '../services/cloud_sync_service.dart';

Future<void> showCloudSyncSheet(
  BuildContext context, {
  required CloudSyncService service,
  required Future<void> Function() onSyncNow,
}) {
  return showModalBottomSheet<void>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (context) =>
        _CloudSyncSheet(service: service, onSyncNow: onSyncNow),
  );
}

class _CloudSyncSheet extends StatefulWidget {
  const _CloudSyncSheet({required this.service, required this.onSyncNow});

  final CloudSyncService service;
  final Future<void> Function() onSyncNow;

  @override
  State<_CloudSyncSheet> createState() => _CloudSyncSheetState();
}

class _CloudSyncSheetState extends State<_CloudSyncSheet> {
  final _emailController = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _sendLink() async {
    setState(() => _busy = true);
    try {
      await widget.service.sendMagicLink(_emailController.text);
    } on FormatException catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(error.message)));
      }
    } on Object {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Не удалось отправить ссылку для входа'),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _syncNow() async {
    setState(() => _busy = true);
    await widget.onSyncNow();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedPadding(
      duration: const Duration(milliseconds: 180),
      padding: EdgeInsets.fromLTRB(
        20,
        2,
        20,
        MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: ValueListenableBuilder<CloudSyncStatus>(
          valueListenable: widget.service.status,
          builder: (context, status, _) {
            final signedIn = widget.service.signedIn;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        color: context.planner.sageSoft,
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Icon(
                        signedIn
                            ? Icons.cloud_done_rounded
                            : Icons.cloud_sync_rounded,
                        color: context.planner.sage,
                        size: 29,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Синхронизация',
                            style: Theme.of(context).textTheme.headlineSmall,
                          ),
                          Text(
                            signedIn
                                ? widget.service.userEmail ??
                                      'Аккаунт подключён'
                                : 'Один план на всех устройствах',
                            style: TextStyle(color: context.planner.inkMuted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                PlannerSurface(
                  radius: 22,
                  color: context.planner.surfaceRaised,
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        _statusIcon(status.phase),
                        color: _statusColor(context, status.phase),
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Text(
                          status.message,
                          style: const TextStyle(
                            height: 1.35,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (!widget.service.configured) ...[
                  Text(
                    'Сервер ещё не привязан к этой сборке. Локальные данные продолжают работать и не потеряются.',
                    style: TextStyle(
                      color: context.planner.inkMuted,
                      height: 1.45,
                    ),
                  ),
                ] else if (!signedIn) ...[
                  TextField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.email],
                    onSubmitted: (_) => _busy ? null : _sendLink(),
                    decoration: const InputDecoration(
                      labelText: 'Электронная почта',
                      hintText: 'name@example.com',
                      prefixIcon: Icon(Icons.alternate_email_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Пароль не нужен. Supabase пришлёт одноразовую безопасную ссылку. Данные каждого пользователя изолированы политиками RLS.',
                    style: TextStyle(
                      color: context.planner.inkMuted,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: _busy ? null : _sendLink,
                    icon: const Icon(Icons.mark_email_read_rounded),
                    label: Text(_busy ? 'Отправляем…' : 'Получить ссылку'),
                  ),
                ] else ...[
                  FilledButton.icon(
                    onPressed: _busy ? null : _syncNow,
                    icon: const Icon(Icons.sync_rounded),
                    label: Text(_busy ? 'Синхронизация…' : 'Синхронизировать'),
                  ),
                  const SizedBox(height: 8),
                  TextButton.icon(
                    onPressed: _busy ? null : widget.service.signOut,
                    icon: const Icon(Icons.logout_rounded),
                    label: const Text('Отключить аккаунт на устройстве'),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

IconData _statusIcon(CloudSyncPhase phase) => switch (phase) {
  CloudSyncPhase.synced => Icons.check_circle_rounded,
  CloudSyncPhase.syncing || CloudSyncPhase.sendingLink => Icons.sync_rounded,
  CloudSyncPhase.waitingForLink => Icons.mark_email_unread_rounded,
  CloudSyncPhase.offline => Icons.cloud_off_rounded,
  CloudSyncPhase.error => Icons.error_rounded,
  CloudSyncPhase.disabled => Icons.cloud_queue_rounded,
  CloudSyncPhase.signedOut => Icons.person_outline_rounded,
};

Color _statusColor(BuildContext context, CloudSyncPhase phase) =>
    switch (phase) {
      CloudSyncPhase.error => Theme.of(context).colorScheme.error,
      CloudSyncPhase.offline => const Color(0xFFC17A4A),
      _ => context.planner.sage,
    };
