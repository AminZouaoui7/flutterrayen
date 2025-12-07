import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';

class FirebaseConfig {
  static FirebaseApp? _app;
  static bool _initialized = false;

  /// Firebase configuration for softyeducation-766b8
  /// TODO: Replace these values with your actual Firebase credentials
  static const FirebaseOptions _firebaseOptions = FirebaseOptions(
    apiKey: String.fromEnvironment('FIREBASE_API_KEY', defaultValue: 'YOUR_API_KEY'),
    authDomain: String.fromEnvironment('FIREBASE_AUTH_DOMAIN', defaultValue: 'softyeducation-766b8.firebaseapp.com'),
    projectId: String.fromEnvironment('FIREBASE_PROJECT_ID', defaultValue: 'softyeducation-766b8'),
    storageBucket: String.fromEnvironment('FIREBASE_STORAGE_BUCKET', defaultValue: 'softyeducation-766b8.appspot.com'),
    messagingSenderId: String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID', defaultValue: 'YOUR_SENDER_ID'),
    appId: String.fromEnvironment('FIREBASE_APP_ID', defaultValue: 'YOUR_APP_ID'),
    measurementId: String.fromEnvironment('FIREBASE_MEASUREMENT_ID', defaultValue: 'YOUR_MEASUREMENT_ID'),
  );

  /// Initialize Firebase
  static Future<void> initialize() async {
    if (_initialized) {
      return;
    }

    try {
      _app = await Firebase.initializeApp(
        options: _firebaseOptions,
      );

      // Validate configuration in debug mode
      if (kDebugMode) {
        _validateConfiguration();
      }

      // Connect to emulators in debug mode if needed
      if (kDebugMode && _useEmulators) {
        await _connectToEmulators();
      }

      _initialized = true;
      if (kDebugMode) {
        print('✅ Firebase initialized successfully for softyeducation-766b8');
      }
    } catch (e) {
      if (kDebugMode) {
        print('❌ Firebase initialization error: $e');
      }
      rethrow;
    }
  }

  /// Check if using emulators (set this based on your environment)
  static const bool _useEmulators = false; // Change to true for local development

  /// Validate Firebase configuration
  static void _validateConfiguration() {
    final missing = <String>[];
    if (_firebaseOptions.apiKey == 'YOUR_API_KEY') missing.add('apiKey');
    if (_firebaseOptions.messagingSenderId == 'YOUR_SENDER_ID') missing.add('messagingSenderId');
    if (_firebaseOptions.appId == 'YOUR_APP_ID') missing.add('appId');

    if (missing.isNotEmpty) {
      print('⚠️  Missing Firebase configuration: ${missing.join(", ")}');
      print('Please update firebase_config.dart with your Firebase credentials.');
      print('Project: softyeducation-766b8');
    }
  }

  /// Connect to Firebase emulators (for local development)
  static Future<void> _connectToEmulators() async {
    try {
      // Connect Auth emulator
      await FirebaseAuth.instance.useAuthEmulator('localhost', 9099);

      // Connect Firestore emulator
      FirebaseFirestore.instance.useFirestoreEmulator('localhost', 8080);

      // Connect Storage emulator
      await FirebaseStorage.instance.useStorageEmulator('localhost', 9199);

      print('🔧 Connected to Firebase emulators');
    } catch (e) {
      // Emulators might already be connected
      if (kDebugMode) {
        print('⚠️  Emulator connection: $e');
      }
    }
  }

  /// Get Firebase app instance
  static FirebaseApp get app {
    if (_app == null) {
      throw Exception('Firebase not initialized. Call FirebaseConfig.initialize() first.');
    }
    return _app!;
  }

  /// Get Auth instance
  static FirebaseAuth get auth => FirebaseAuth.instance;

  /// Get Firestore instance
  static FirebaseFirestore get firestore => FirebaseFirestore.instance;

  /// Get Storage instance
  static FirebaseStorage get storage => FirebaseStorage.instance;

  /// Check if Firebase is initialized
  static bool get isInitialized => _initialized;
}