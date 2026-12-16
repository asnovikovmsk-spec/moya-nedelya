import 'backup_platform_stub.dart'
    if (dart.library.io) 'backup_platform_io.dart'
    if (dart.library.html) 'backup_platform_web.dart'
    as platform;

Future<void> saveBackupText(String contents, {required String fileName}) =>
    platform.saveBackupText(contents, fileName: fileName);

Future<String?> pickBackupText() => platform.pickBackupText();
