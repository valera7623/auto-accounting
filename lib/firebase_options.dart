import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

/// Параметры проекта Firebase `avto-uchet-7623`.
class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform == TargetPlatform.android) return android;
    throw UnsupportedError('Firebase Analytics задан только для Android.');
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyCR8LGj37B8mIwuKoZOIuLBIYM9NJMJHz0',
    appId: '1:853151795737:android:4789de2b8a5b3408527888',
    messagingSenderId: '853151795737',
    projectId: 'avto-uchet-7623',
    storageBucket: 'avto-uchet-7623.firebasestorage.app',
  );
}
