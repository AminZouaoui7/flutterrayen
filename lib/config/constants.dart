class Collections {
  static const String users = 'users';
  static const String courses = 'courses';
  static const String lessons = 'lessons';
  static const String modules = 'modules';
  static const String enrollments = 'enrollments';
  static const String reviews = 'reviews';
  static const String messages = 'messages';
  static const String payments = 'payments';
  static const String promotions = 'promotions';
  static const String certificates = 'certificates';
  static const String notifications = 'notifications';
}

class AppConstants {
  static const String appName = 'Softy Education';
  static const String appVersion = '1.0.0';

  // Firebase Project
  static const String firebaseProjectId = 'softyeducation-766b8';

  // Storage paths
  static const String avatarsPath = 'users';
  static const String coursesPath = 'courses';
  static const String lessonsPath = 'lessons';
  static const String certificatesPath = 'certificates';

  // File size limits
  static const int maxFileSize = 100 * 1024 * 1024; // 100MB
  static const int maxImageSize = 5 * 1024 * 1024; // 5MB
  static const int maxVideoSize = 500 * 1024 * 1024; // 500MB
  static const int maxPdfSize = 20 * 1024 * 1024; // 20MB

  // Pagination
  static const int defaultPageSize = 20;
  static const int coursesPerPage = 12;

  // Cache duration
  static const int userCacheDuration = 30000; // 30 seconds

  // Course settings
  static const int minCourseTitleLength = 5;
  static const int maxCourseTitleLength = 100;
  static const int minCourseDescriptionLength = 20;
  static const int maxCourseDescriptionLength = 5000;

  // Review settings
  static const int minReviewLength = 10;
  static const int maxReviewLength = 1000;

  // Payment
  static const String paymeeCurrency = 'TND';
  static const int paymeeDecimalPlaces = 3;
}

class ErrorMessages {
  static const String networkError = 'Erreur de connexion. Veuillez vérifier votre connexion internet.';
  static const String unknownError = 'Une erreur est survenue. Veuillez réessayer.';
  static const String authenticationRequired = 'Vous devez être connecté pour accéder à cette page.';
  static const String insufficientPermissions = 'Vous n\'avez pas les permissions nécessaires.';
  static const String accountBlocked = 'Votre compte a été bloqué. Veuillez contacter le support.';
  static const String invalidCredentials = 'Email ou mot de passe incorrect.';
  static const String emailAlreadyInUse = 'Cet email est déjà utilisé.';
  static const String weakPassword = 'Le mot de passe doit contenir au moins 8 caractères.';
  static const String invalidEmail = 'Adresse email invalide.';
  static const String userNotFound = 'Utilisateur non trouvé.';
  static const String coursesNotFound = 'Aucun cours trouvé.';
  static const String paymentFailed = 'Le paiement a échoué. Veuillez réessayer.';
  static const String uploadFailed = 'Le téléchargement a échoué. Veuillez réessayer.';
}

class SuccessMessages {
  static const String loginSuccess = 'Connexion réussie !';
  static const String registerSuccess = 'Inscription réussie ! Veuillez vérifier votre email.';
  static const String logoutSuccess = 'Déconnexion réussie.';
  static const String profileUpdated = 'Profil mis à jour avec succès.';
  static const String courseCreated = 'Cours créé avec succès.';
  static const String courseUpdated = 'Cours mis à jour avec succès.';
  static const String courseDeleted = 'Cours supprimé avec succès.';
  static const String enrollmentSuccess = 'Inscription au cours réussie !';
  static const String paymentSuccess = 'Paiement effectué avec succès !';
  static const String reviewSubmitted = 'Avis soumis avec succès.';
  static const String uploadSuccess = 'Fichier téléchargé avec succès.';
}

class RouteNames {
  static const String home = '/';
  static const String login = '/login';
  static const String register = '/register';
  static const String forgotPassword = '/forgot-password';
  static const String profile = '/profile';
  static const String courses = '/courses';
  static const String courseDetail = '/courses/:id';
  static const String myCourses = '/my-courses';
  static const String checkout = '/checkout';
  static const String checkoutSuccess = '/checkout/success';
  static const String checkoutCancel = '/checkout/cancel';
  static const String blocked = '/blocked';
  static const String unauthorized = '/unauthorized';

  // Role-specific routes
  static const String adminDashboard = '/admin';
  static const String teacherDashboard = '/teacher';
  static const String studentDashboard = '/student';
}
// Dans constants.dart
