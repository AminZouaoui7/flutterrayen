
import 'package:intl/intl.dart';

class Utils {
  // ============================================
  // Date & Time Formatting
  // ============================================

  /// Format date
  static String formatDate(DateTime date, {String format = 'dd/MM/yyyy'}) {
    final formatter = DateFormat(format);
    return formatter.format(date);
  }

  /// Format date with time
  static String formatDateTime(DateTime date, {String format = 'dd/MM/yyyy HH:mm'}) {
    final formatter = DateFormat(format);
    return formatter.format(date);
  }

  /// Format timestamp
  static String formatTimestamp(int timestamp, {String format = 'dd/MM/yyyy'}) {
    final date = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return formatDate(date, format: format);
  }

  /// Get time ago (French)
  static String getTimeAgo(DateTime dateTime) {
    final now = DateTime.now();
    final difference = now.difference(dateTime);

    if (difference.inDays > 365) {
      final years = (difference.inDays / 365).floor();
      return 'il y a $years ${years == 1 ? "an" : "ans"}';
    } else if (difference.inDays > 30) {
      final months = (difference.inDays / 30).floor();
      return 'il y a $months mois';
    } else if (difference.inDays > 0) {
      return 'il y a ${difference.inDays} ${difference.inDays == 1 ? "jour" : "jours"}';
    } else if (difference.inHours > 0) {
      return 'il y a ${difference.inHours} ${difference.inHours == 1 ? "heure" : "heures"}';
    } else if (difference.inMinutes > 0) {
      return 'il y a ${difference.inMinutes} ${difference.inMinutes == 1 ? "minute" : "minutes"}';
    } else {
      return "à l'instant";
    }
  }

  // ============================================
  // Currency & Number Formatting
  // ============================================

  /// Format currency (Tunisian Dinar)
  static String formatCurrency(double amount, {String symbol = 'TND', int decimalDigits = 3}) {
    final formatter = NumberFormat.currency(
      symbol: symbol,
      decimalDigits: decimalDigits,
    );
    return formatter.format(amount);
  }

  /// Format number
  static String formatNumber(num number, {int decimalDigits = 2}) {
    final formatter = NumberFormat.decimalPattern();
    formatter.minimumFractionDigits = decimalDigits;
    formatter.maximumFractionDigits = decimalDigits;
    return formatter.format(number);
  }

  // ============================================
  // Validation
  // ============================================

  /// Validate email
  static bool isValidEmail(String email) {
    final emailRegex = RegExp(
      r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$',
    );
    return emailRegex.hasMatch(email);
  }

  /// Validate phone number (Tunisian format)
  static bool isValidPhone(String phone) {
    // Remove spaces and special chars
    final cleaned = phone.replaceAll(RegExp(r'[^\d]'), '');

    // Tunisian mobile: starts with 2-9, 8 digits total
    // Or with country code: +216 followed by 8 digits
    final tunisianRegex = RegExp(r'^(\+216)?[2-9]\d{7}$');
    return tunisianRegex.hasMatch(cleaned);
  }

  /// Validate password strength
  static bool isStrongPassword(String password) {
    // At least 8 characters, 1 uppercase, 1 lowercase, 1 number
    if (password.length < 8) return false;

    final hasUppercase = password.contains(RegExp(r'[A-Z]'));
    final hasLowercase = password.contains(RegExp(r'[a-z]'));
    final hasDigits = password.contains(RegExp(r'[0-9]'));

    return hasUppercase && hasLowercase && hasDigits;
  }

  /// Get password strength (0-4)
  static int getPasswordStrength(String password) {
    int strength = 0;

    if (password.length >= 8) strength++;
    if (password.length >= 12) strength++;
    if (password.contains(RegExp(r'[A-Z]')) && password.contains(RegExp(r'[a-z]'))) strength++;
    if (password.contains(RegExp(r'[0-9]'))) strength++;
    if (password.contains(RegExp(r'[!@#$%^&*(),.?":{}|<>]'))) strength++;

    return strength.clamp(0, 4);
  }

  // ============================================
  // String Manipulation
  // ============================================

  /// Truncate text
  static String truncateText(String text, int maxLength, {String suffix = '...'}) {
    if (text.length <= maxLength) return text;
    return '${text.substring(0, maxLength)}$suffix';
  }

  /// Capitalize first letter
  static String capitalize(String text) {
    if (text.isEmpty) return text;
    return text[0].toUpperCase() + text.substring(1);
  }

  /// Capitalize each word
  static String capitalizeWords(String text) {
    return text.split(' ').map((word) => capitalize(word)).join(' ');
  }

  /// Convert to slug
  static String toSlug(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[^\w\s-]'), '')
        .replaceAll(RegExp(r'\s+'), '-');
  }

  /// Generate random ID
  static String generateId({int length = 20}) {
    const chars = 'abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    var result = '';

    for (var i = 0; i < length; i++) {
      result += chars[(random + i) % chars.length];
    }

    return result;
  }

  // ============================================
  // Parsing
  // ============================================

  /// Parse double safely
  static double? parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  /// Parse int safely
  static int? parseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value);
    return null;
  }

  // ============================================
  // File Helpers
  // ============================================

  /// Show file size in human-readable format
  static String formatFileSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    if (bytes < 1024 * 1024 * 1024) {
      return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
    }
    return '${(bytes / (1024 * 1024 * 1024)).toStringAsFixed(2)} GB';
  }

  /// Get file extension
  static String getFileExtension(String fileName) {
    return fileName.split('.').last.toLowerCase();
  }

  /// Check if image file
  static bool isImageFile(String fileName) {
    final ext = getFileExtension(fileName);
    return ['jpg', 'jpeg', 'png', 'gif', 'bmp', 'webp'].contains(ext);
  }

  /// Check if video file
  static bool isVideoFile(String fileName) {
    final ext = getFileExtension(fileName);
    return ['mp4', 'avi', 'mov', 'wmv', 'flv', 'mkv', 'webm'].contains(ext);
  }

  /// Check if PDF file
  static bool isPdfFile(String fileName) {
    final ext = getFileExtension(fileName);
    return ext == 'pdf';
  }

  // ============================================
  // Collection Helpers
  // ============================================

  /// Deep copy map
  static Map<String, dynamic> deepCopyMap(Map<String, dynamic> original) {
    return Map<String, dynamic>.from(original.map(
          (key, value) {
        if (value is Map) {
          return MapEntry(key, deepCopyMap(value as Map<String, dynamic>));
        } else if (value is List) {
          return MapEntry(key, List.from(value));
        }
        return MapEntry(key, value);
      },
    ));
  }

  /// Group list by key
  static Map<K, List<T>> groupBy<T, K>(
      List<T> list,
      K Function(T) keyFunction,
      ) {
    final map = <K, List<T>>{};
    for (final item in list) {
      final key = keyFunction(item);
      map.putIfAbsent(key, () => []).add(item);
    }
    return map;
  }

  // ============================================
  // UI Helpers
  // ============================================

  /// Get initials from name
  static String getInitials(String name, {int maxLength = 2}) {
    final parts = name.trim().split(' ');
    if (parts.isEmpty) return '';

    if (parts.length == 1) {
      return parts[0].substring(0, maxLength.clamp(0, parts[0].length)).toUpperCase();
    }

    return parts
        .take(maxLength)
        .map((part) => part.isNotEmpty ? part[0].toUpperCase() : '')
        .join();
  }

  /// Generate color from string (for avatars)
  static int colorFromString(String text) {
    int hash = 0;
    for (int i = 0; i < text.length; i++) {
      hash = text.codeUnitAt(i) + ((hash << 5) - hash);
    }

    final r = (hash & 0xFF0000) >> 16;
    final g = (hash & 0x00FF00) >> 8;
    final b = hash & 0x0000FF;

    return 0xFF000000 | (r << 16) | (g << 8) | b;
  }
}

/// Tailwind-like utility function (cn from clsx + tailwind-merge)
/// Note: Flutter doesn't have tailwind, but this can be useful for combining class-like strings
String cn(List<String> classes) {
  return classes.where((c) => c.isNotEmpty).join(' ');
}