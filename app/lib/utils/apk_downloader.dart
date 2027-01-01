import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../state/app_state.dart';
import 'apk_downloader_stub.dart'
    if (dart.library.js_interop) 'apk_downloader_web.dart';

/// Test-only override allowing VM widget tests (`kIsWeb == false`) to verify
/// Web-only APK download controls without altering Android app behavior.
@visibleForTesting
bool debugForceShowApkDownload = false;

/// Optional callback observed in widget tests when an APK download is triggered.
@visibleForTesting
void Function(String url)? debugOnApkDownloadTriggered;

/// True strictly on Flutter Web (or when explicitly enabled in a widget test),
/// so installed Android APK users never see a redundant "Download Android APK" button.
bool get isApkDownloadAvailable => kIsWeb || debugForceShowApkDownload;

/// Starts a 1-click browser download of the standalone Android `.apk` and shows
/// clear tactile confirmation feedback.
void downloadAndroidApk(BuildContext context) {
  HapticFeedback.selectionClick();
  final url = AppState.apkDownloadUrl;
  debugOnApkDownloadTriggered?.call(url);
  triggerBrowserApkDownload(url: url, fileName: 'KiloMoo.apk');
  final messenger = ScaffoldMessenger.maybeOf(context);
  messenger
    ?..hideCurrentSnackBar()
    ..showSnackBar(
      const SnackBar(
        content: Text(
          'Downloading KiloMoo.apk — open the downloaded file on your Android phone to install.',
        ),
        duration: Duration(seconds: 4),
      ),
    );
}
