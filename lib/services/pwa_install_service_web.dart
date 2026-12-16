// ignore_for_file: avoid_web_libraries_in_flutter, deprecated_member_use

import 'dart:html' as html;

const _hintKey = 'moya_nedelya.pwa_install_hint_seen.v1';

bool shouldShowPwaInstallHint() {
  final userAgent = html.window.navigator.userAgent.toLowerCase();
  final isAppleMobile =
      userAgent.contains('iphone') ||
      userAgent.contains('ipad') ||
      userAgent.contains('ipod');
  final standalone = html.window
      .matchMedia('(display-mode: standalone)')
      .matches;
  return isAppleMobile &&
      !standalone &&
      html.window.localStorage[_hintKey] != 'true';
}

void markPwaInstallHintSeen() {
  html.window.localStorage[_hintKey] = 'true';
}
