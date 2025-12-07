/// Environment Configuration for softyeducation-766b8
///
/// IMPORTANT: Create a file named `.env` in the root of your project
/// and add your Firebase credentials:
///
/// ```
/// FIREBASE_API_KEY=your_api_key_here
/// FIREBASE_AUTH_DOMAIN=softyeducation-766b8.firebaseapp.com
/// FIREBASE_PROJECT_ID=softyeducation-766b8
/// FIREBASE_STORAGE_BUCKET=softyeducation-766b8.appspot.com
/// FIREBASE_MESSAGING_SENDER_ID=your_sender_id
/// FIREBASE_APP_ID=your_app_id
/// FIREBASE_MEASUREMENT_ID=your_measurement_id
/// ```
///
/// Then use flutter_dotenv package to load these values

class EnvConfig {
  // Pour utiliser les variables d'environnement avec flutter_dotenv:
  // 1. Ajoutez dans pubspec.yaml:
  //    dependencies:
  //      flutter_dotenv: ^5.1.0
  //
  //    flutter:
  //      assets:
  //        - .env
  //
  // 2. Créez un fichier .env à la racine du projet
  //
  // 3. Dans main.dart, chargez le fichier:
  //    import 'package:flutter_dotenv/flutter_dotenv.dart';
  //    await dotenv.load(fileName: ".env");
  //
  // 4. Utilisez: dotenv.env['FIREBASE_API_KEY']

  // Configuration pour softyeducation-766b8
  static const String firebaseApiKey = String.fromEnvironment(
    'FIREBASE_API_KEY',
    defaultValue: 'YOUR_API_KEY',
  );

  static const String firebaseAuthDomain = String.fromEnvironment(
    'FIREBASE_AUTH_DOMAIN',
    defaultValue: 'softyeducation-766b8.firebaseapp.com',
  );

  static const String firebaseProjectId = String.fromEnvironment(
    'FIREBASE_PROJECT_ID',
    defaultValue: 'softyeducation-766b8',
  );

  static const String firebaseStorageBucket = String.fromEnvironment(
    'FIREBASE_STORAGE_BUCKET',
    defaultValue: 'softyeducation-766b8.appspot.com',
  );

  static const String firebaseMessagingSenderId = String.fromEnvironment(
    'FIREBASE_MESSAGING_SENDER_ID',
    defaultValue: 'YOUR_SENDER_ID',
  );

  static const String firebaseAppId = String.fromEnvironment(
    'FIREBASE_APP_ID',
    defaultValue: 'YOUR_APP_ID',
  );

  static const String firebaseMeasurementId = String.fromEnvironment(
    'FIREBASE_MEASUREMENT_ID',
    defaultValue: 'YOUR_MEASUREMENT_ID',
  );
}