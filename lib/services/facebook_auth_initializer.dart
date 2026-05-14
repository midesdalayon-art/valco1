import 'package:flutter/foundation.dart';
import 'package:flutter_facebook_auth/flutter_facebook_auth.dart';

const String facebookAppId = '1282240777194640';
const String facebookSdkVersion = 'v20.0';

Future<void> initializeFacebookAuthSdk() async {
  if (!kIsWeb && defaultTargetPlatform != TargetPlatform.macOS) {
    return;
  }

  if (FacebookAuth.i.isWebSdkInitialized) {
    return;
  }

  await FacebookAuth.i.webAndDesktopInitialize(
    appId: facebookAppId,
    cookie: true,
    xfbml: true,
    version: facebookSdkVersion,
  );
}
