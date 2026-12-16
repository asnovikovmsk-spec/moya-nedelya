// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:async';
import 'dart:html' as html;

Future<void> saveBackupText(String contents, {required String fileName}) async {
  final blob = html.Blob(<Object>[contents], 'application/json;charset=utf-8');
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement(href: url)
    ..download = fileName
    ..style.display = 'none';
  html.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  html.Url.revokeObjectUrl(url);
}

Future<String?> pickBackupText() async {
  final input = html.FileUploadInputElement()
    ..accept = '.json,application/json';
  input.click();
  await input.onChange.first;
  final files = input.files;
  if (files == null || files.isEmpty) return null;
  final reader = html.FileReader()..readAsText(files.first);
  await reader.onLoad.first;
  return reader.result as String?;
}
