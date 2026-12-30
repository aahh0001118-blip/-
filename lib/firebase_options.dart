import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

// Copy the matching client values from Firebase Console > Project settings >
// Your apps into the --dart-define values used for the Android build.
// Never put service-account credentials in this file.
class DefaultFirebaseOptions {
  static const expectedProjectId = 'qitaa-89be1';

  static FirebaseOptions get currentPlatform {
    if (defaultTargetPlatform != TargetPlatform.android) {
      throw UnsupportedError('QITAA Firebase is configured for Android only.');
    }
    return android;
  }

  static const android = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY'),
    appId: String.fromEnvironment('FIREBASE_APP_ID'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID'),
    storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET'),
  );

  static bool get isConfigured =>
      android.apiKey.isNotEmpty &&
      android.appId.isNotEmpty &&
      android.messagingSenderId.isNotEmpty &&
      android.projectId == expectedProjectId &&
      (android.storageBucket?.isNotEmpty ?? false);
}
