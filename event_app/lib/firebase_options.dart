// File generated for project event-app-a93cd using Firebase SDK config.
// ignore_for_file: type=lint
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

/// Default [FirebaseOptions] for use with your Firebase apps.
///
/// Reuses the existing Firebase project `event-app-a93cd` for Android and Web.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for iOS yet. '
          'Register an iOS app in Firebase project event-app-a93cd and run '
          'flutterfire configure to add iOS options.',
        );
      case TargetPlatform.macOS:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for macOS.',
        );
      case TargetPlatform.windows:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Windows.',
        );
      case TargetPlatform.linux:
        throw UnsupportedError(
          'DefaultFirebaseOptions have not been configured for Linux.',
        );
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyALL7IL402OFM7nEs-FTkPJn1bXeVnYbaU',
    appId: '1:403312611314:web:77a725dbbc6d27be3de56b',
    messagingSenderId: '403312611314',
    projectId: 'event-app-a93cd',
    authDomain: 'event-app-a93cd.firebaseapp.com',
    storageBucket: 'event-app-a93cd.firebasestorage.app',
    measurementId: 'G-SQDKRT2471',
  );

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyA3-aW21uUg-AAHB13TtLi-WJ8Zbjt8c7Q',
    appId: '1:403312611314:android:59528bc4bba92aa83de56b',
    messagingSenderId: '403312611314',
    projectId: 'event-app-a93cd',
    storageBucket: 'event-app-a93cd.firebasestorage.app',
  );
}
