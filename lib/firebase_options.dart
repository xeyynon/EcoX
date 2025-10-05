// lib/firebase_options.dart

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      case TargetPlatform.iOS:
        return ios;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are not supported for this platform.',
        );
    }
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: "AIzaSyBgVSzyu1eBhxfA3plxGrnrpgqUcUhVqRM",
    authDomain: "studio-5053909228-90740.firebaseapp.com",
    projectId: "studio-5053909228-90740",
    storageBucket: "studio-5053909228-90740.firebasestorage.app",
    messagingSenderId: "627075700913",
    appId: "1:627075700913:web:fdd0d73e2ecbf35bf6aa90",
  );

  // You need to also configure Android + iOS if you want native builds
  static const FirebaseOptions android = FirebaseOptions(
    apiKey: "AIzaSyBgVSzyu1eBhxfA3plxGrnrpgqUcUhVqRM",
    projectId: "studio-5053909228-90740",
    storageBucket: "studio-5053909228-90740.firebasestorage.app",
    messagingSenderId: "627075700913",
    appId:
        "1:627075700913:web:fdd0d73e2ecbf35bf6aa90", // ⚠️ replace with real Android appId
  );

  static const FirebaseOptions ios = FirebaseOptions(
    apiKey: "AIzaSyBgVSzyu1eBhxfA3plxGrnrpgqUcUhVqRM",
    projectId: "studio-5053909228-90740",
    storageBucket: "studio-5053909228-90740.firebasestorage.app",
    messagingSenderId: "627075700913",
    appId:
        "1:627075700913:web:fdd0d73e2ecbf35bf6aa90", // ⚠️ replace with real iOS appId
    iosBundleId:
        "com.example.ecox", // ⚠️ replace with your actual iOS bundle ID
  );
}
