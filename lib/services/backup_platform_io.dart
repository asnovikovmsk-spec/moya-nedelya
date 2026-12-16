import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

Future<void> saveBackupText(String contents, {required String fileName}) async {
  final directory = await getTemporaryDirectory();
  final file = File('${directory.path}${Platform.pathSeparator}$fileName');
  await file.writeAsString(contents, flush: true);
  await SharePlus.instance.share(
    ShareParams(
      files: <XFile>[XFile(file.path, mimeType: 'application/json')],
      subject: 'Резервная копия «Моя неделя»',
      text: 'Сохраните файл в облако или отправьте на другое устройство.',
    ),
  );
}

Future<String?> pickBackupText() async {
  final result = await FilePicker.platform.pickFiles(
    type: FileType.custom,
    allowedExtensions: const <String>['json'],
    withData: false,
  );
  final path = result?.files.single.path;
  return path == null ? null : File(path).readAsString();
}
