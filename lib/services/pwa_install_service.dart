import 'pwa_install_service_stub.dart'
    if (dart.library.html) 'pwa_install_service_web.dart'
    as platform;

bool shouldShowPwaInstallHint() => platform.shouldShowPwaInstallHint();

void markPwaInstallHintSeen() => platform.markPwaInstallHintSeen();
