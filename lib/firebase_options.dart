// File: lib/firebase_options.dart
// Firebase settings for the OPTIMAL app (project: optimal-c9897).
// Web is configured. Android and iOS get added later, the same way.

import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart' show kIsWeb;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    if (kIsWeb) {
      return web;
    }
    throw UnsupportedError(
      'DefaultFirebaseOptions are only configured for web so far. '
      'Add the Android/iOS settings before running on a phone.',
    );
  }

  static const FirebaseOptions web = FirebaseOptions(
    apiKey: 'AIzaSyBipB_NfEUyfRWWllqccizWwVVyE7H1FtI',
    appId: '1:766376977520:web:62d52bfedb61a97599c0b5',
    messagingSenderId: '766376977520',
    projectId: 'optimal-c9897',
    authDomain: 'optimal-c9897.firebaseapp.com',
    storageBucket: 'optimal-c9897.firebasestorage.app',
  );
}
