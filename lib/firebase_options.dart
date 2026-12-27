
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static String get _apiKey =>
      const String.fromEnvironment('FIREBASE_API_KEY');

  static FirebaseOptions get currentPlatform {
    if (kIsWeb) return web;

    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      case TargetPlatform.macOS:
        return macos;
      case TargetPlatform.windows:
        return windows;
      default:
        throw UnsupportedError('Platform not supported.');
    }
  }

  static FirebaseOptions get web => FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:660282770461:web:73313882f2559f149532f4',
    messagingSenderId: '660282770461',
    projectId: 'speakai-71f81',
    authDomain: 'speakai-71f81.firebaseapp.com',
    storageBucket: 'speakai-71f81.firebasestorage.app',
    measurementId: 'G-SNHZWXWMYE',
  );

  static FirebaseOptions get android => FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:660282770461:android:82463f7c63d767269532f4',
    messagingSenderId: '660282770461',
    projectId: 'speakai-71f81',
    storageBucket: 'speakai-71f81.firebasestorage.app',
  );

  static FirebaseOptions get ios => FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:660282770461:ios:e0aa449f6ad0cb779532f4',
    messagingSenderId: '660282770461',
    projectId: 'speakai-71f81',
    storageBucket: 'speakai-71f81.firebasestorage.app',
    iosBundleId: 'com.example.speakAi',
  );

  static FirebaseOptions get macos => ios;

  static FirebaseOptions get windows => FirebaseOptions(
    apiKey: _apiKey,
    appId: '1:660282770461:web:1825b5e88813c1769532f4',
    messagingSenderId: '660282770461',
    projectId: 'speakai-71f81',
    authDomain: 'speakai-71f81.firebaseapp.com',
    storageBucket: 'speakai-71f81.firebasestorage.app',
    measurementId: 'G-ZCGYC7VWLL',
  );
}
