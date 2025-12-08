// lib/services/paymee_service.dart
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/course_model.dart';
import '../models/promotion_model.dart';

// ============================================
// Configuration Paymee
// ============================================

class PaymeeConfig {
  // Mode sandbox pour le développement
  static const bool useSandbox = true;

  // Clés de test Paymee Sandbox (pour développement)
  static const String sandboxApiKey = '719b2e335b1fc80ea0e4aa625ef7c4aa4e57f1b3';
  static const String sandboxVendorId = '3227';

  // URL de l'application (à adapter)
  static const String appUrl = 'https://rayen-app.com';

  // Pour production, utilisez les clés de production
  static String get apiKey {
    return useSandbox ? sandboxApiKey : '';
  }

  static String get vendorId {
    return useSandbox ? sandboxVendorId : '';
  }
}

// ============================================
// Paymee Integration Types
// ============================================

class PaymeeInitRequest {
  final String vendor;
  final double amount;
  final String note;
  final String firstName;
  final String lastName;
  final String email;
  final String? phone;
  final String returnUrl;
  final String cancelUrl;
  final String? webhookUrl;
  final String? orderId;

  PaymeeInitRequest({
    required this.vendor,
    required this.amount,
    required this.note,
    required this.firstName,
    required this.lastName,
    required this.email,
    this.phone,
    required this.returnUrl,
    required this.cancelUrl,
    this.webhookUrl,
    this.orderId,
  });

  Map<String, dynamic> toJson() {
    return {
      'vendor': vendor,
      'amount': amount,
      'note': note,
      'first_name': firstName,
      'last_name': lastName,
      'email': email,
      if (phone != null) 'phone': phone,
      'return_url': returnUrl,
      'cancel_url': cancelUrl,
      if (webhookUrl != null) 'webhook_url': webhookUrl,
      if (orderId != null) 'order_id': orderId,
    };
  }
}

class PaymeeInitResponse {
  final bool status;
  final String message;
  final int code;
  final PaymeeInitData data;

  PaymeeInitResponse({
    required this.status,
    required this.message,
    required this.code,
    required this.data,
  });

  factory PaymeeInitResponse.fromJson(Map<String, dynamic> json) {
    return PaymeeInitResponse(
      status: json['status'] ?? false,
      message: json['message'] ?? '',
      code: json['code'] ?? 0,
      data: PaymeeInitData.fromJson(json['data'] ?? {}),
    );
  }
}

class PaymeeInitData {
  final String token;
  final String paymentUrl;

  PaymeeInitData({
    required this.token,
    required this.paymentUrl,
  });

  factory PaymeeInitData.fromJson(Map<String, dynamic> json) {
    return PaymeeInitData(
      token: json['token'] ?? '',
      paymentUrl: json['payment_url'] ?? '',
    );
  }
}

class PaymeeCheckResponse {
  final bool status;
  final String message;
  final int code;
  final PaymeeCheckData data;

  PaymeeCheckResponse({
    required this.status,
    required this.message,
    required this.code,
    required this.data,
  });

  factory PaymeeCheckResponse.fromJson(Map<String, dynamic> json) {
    return PaymeeCheckResponse(
      status: json['status'] ?? false,
      message: json['message'] ?? '',
      code: json['code'] ?? 0,
      data: PaymeeCheckData.fromJson(json['data'] ?? {}),
    );
  }
}

class PaymeeCheckData {
  final bool paymentStatus;
  final String token;
  final double amount;
  final String? transactionId;
  final String? buyerId;
  final String? paymentDate;

  PaymeeCheckData({
    required this.paymentStatus,
    required this.token,
    required this.amount,
    this.transactionId,
    this.buyerId,
    this.paymentDate,
  });

  factory PaymeeCheckData.fromJson(Map<String, dynamic> json) {
    return PaymeeCheckData(
      paymentStatus: json['payment_status'] ?? false,
      token: json['token'] ?? '',
      amount: (json['amount'] ?? 0).toDouble(),
      transactionId: json['transaction_id'],
      buyerId: json['buyer_id'],
      paymentDate: json['payment_date'],
    );
  }
}

// ============================================
// Payment Parameters
// ============================================

class InitiatePaymentParams {
  final List<Course> courses;
  final double totalAmount;
  final double? discountAmount;
  final String? promotionId;
  final String? promotionCode;
  final Promotion? promotion;
  final String userEmail;
  final String userName;
  final String userId;

  InitiatePaymentParams({
    required this.courses,
    required this.totalAmount,
    this.discountAmount,
    this.promotionId,
    this.promotionCode,
    this.promotion,
    required this.userEmail,
    required this.userName,
    required this.userId,
  });
}

class InitiatePaymentResult {
  final String paymentUrl;
  final String token;
  final String paymentId;

  InitiatePaymentResult({
    required this.paymentUrl,
    required this.token,
    required this.paymentId,
  });
}

class PaymentStatusResult {
  final bool success;
  final String? transactionId;
  final double? amount;
  final String? paymentDate;
  final String? error;

  PaymentStatusResult({
    required this.success,
    this.transactionId,
    this.amount,
    this.paymentDate,
    this.error,
  });
}

// ============================================
// Paymee Service
// ============================================

class PaymeeService {
  String get _baseUrl => PaymeeConfig.useSandbox
      ? 'https://sandbox.paymee.tn/api/v2'
      : 'https://app.paymee.tn/api/v2';

  // ============================================
  // Payment Initialization avec fallback automatique
  // ============================================

  Future<InitiatePaymentResult> initiatePayment(InitiatePaymentParams params) async {
    // Vérifier si Paymee est configuré
    if (PaymeeConfig.apiKey.isEmpty || PaymeeConfig.vendorId.isEmpty) {
      print('⚠️ Paymee non configuré - Passage en mode simulation');
      return _simulatePayment(params);
    }

    try {
      // Generate unique order ID
      final orderId = 'RAYEN_${params.userId}_${DateTime.now().millisecondsSinceEpoch}';

      // Parse name into first/last
      final nameParts = params.userName.split(' ');
      final firstName = nameParts.isNotEmpty ? nameParts[0] : 'User';
      final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : 'Client';

      // Build course titles
      final courseTitles = params.courses.map((c) => c.title).join(', ');
      final note = params.courses.length == 1
          ? 'Achat du cours: ${params.courses.first.title}'
          : 'Achat de ${params.courses.length} cours: ${courseTitles.substring(0, 100)}...';

      // URLs de retour (à configurer selon votre application)
      final returnUrl = '${PaymeeConfig.appUrl}/payment/success?orderId=$orderId';
      final cancelUrl = '${PaymeeConfig.appUrl}/payment/cancel?orderId=$orderId';

      // URL de webhook (IMPORTANT: à configurer dans votre backend)
      final webhookUrl = '${PaymeeConfig.appUrl}/api/paymee/webhook';

      // Build request
      final request = PaymeeInitRequest(
        vendor: PaymeeConfig.vendorId,
        amount: params.totalAmount,
        note: note,
        firstName: firstName,
        lastName: lastName,
        email: params.userEmail,
        returnUrl: returnUrl,
        cancelUrl: cancelUrl,
        webhookUrl: webhookUrl,
        orderId: orderId,
      );

      print('🔐 Tentative de connexion à Paymee...');
      print('💰 Montant: ${params.totalAmount} TND');
      print('📧 Email: ${params.userEmail}');
      print('🆔 Order ID: $orderId');

      final response = await http.post(
        Uri.parse('$_baseUrl/payments/create'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token ${PaymeeConfig.apiKey}',
        },
        body: jsonEncode(request.toJson()),
      ).timeout(const Duration(seconds: 30));

      print('📡 Réponse Paymee: ${response.statusCode}');
      print('📦 Body: ${response.body}');

      if (response.statusCode == 401) {
        throw Exception('Clé API Paymee invalide. Vérifiez vos identifiants.');
      }

      if (response.statusCode == 403) {
        throw Exception('Accès refusé. Vérifiez votre compte Paymee.');
      }

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Erreur Paymee ${response.statusCode}: ${response.reasonPhrase}');
      }

      final responseData = jsonDecode(response.body);
      final data = PaymeeInitResponse.fromJson(responseData);

      if (!data.status) {
        throw Exception(data.message.isNotEmpty
            ? data.message
            : 'Échec de l\'initialisation du paiement');
      }

      print('✅ Paiement Paymee initialisé avec succès!');
      print('🔗 URL de paiement: ${data.data.paymentUrl}');
      print('🔑 Token: ${data.data.token}');

      return InitiatePaymentResult(
        paymentUrl: data.data.paymentUrl,
        token: data.data.token,
        paymentId: orderId,
      );
    } catch (e) {
      print('❌ Erreur Paymee: $e');

      // Fallback vers le mode simulation
      print('🔄 Passage en mode simulation...');
      return _simulatePayment(params);
    }
  }
  // ============================================
  // Payment Status Check
  // ============================================

  Future<PaymentStatusResult> checkPaymentStatus(String token) async {
    // En mode simulation, toujours retourner succès
    if (PaymeeConfig.apiKey.isEmpty) {
      return PaymentStatusResult(
        success: true,
        transactionId: 'SIM_${DateTime.now().millisecondsSinceEpoch}',
        amount: 0,
        paymentDate: DateTime.now().toIso8601String(),
      );
    }

    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/payments/$token/check'),
        headers: {
          'Authorization': 'Token ${PaymeeConfig.apiKey}',
        },
      ).timeout(const Duration(seconds: 30));

      if (response.statusCode != 200) {
        return PaymentStatusResult(
          success: false,
          error: 'Erreur de vérification: ${response.statusCode}',
        );
      }

      final data = PaymeeCheckResponse.fromJson(jsonDecode(response.body));

      return PaymentStatusResult(
        success: data.data.paymentStatus,
        transactionId: data.data.transactionId ?? '',
        amount: data.data.amount,
        paymentDate: data.data.paymentDate ?? '',
      );
    } catch (e) {
      print('Erreur de vérification Paymee: $e');
      return PaymentStatusResult(
        success: false,
        error: e.toString(),
      );
    }
  }

  // ============================================
  // Simulation de paiement (fallback)
  // ============================================

  Future<InitiatePaymentResult> _simulatePayment(InitiatePaymentParams params) async {
    // Simuler un délai réseau
    await Future.delayed(const Duration(seconds: 1));

    final token = 'sim_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomString(12)}';

    return InitiatePaymentResult(
      paymentUrl: '${PaymeeConfig.appUrl}/payment/simulate?token=$token',
      token: token,
      paymentId: 'SIM_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  static Future<InitiatePaymentResult> simulatePayment(InitiatePaymentParams params) async {
    // Simuler un délai réseau
    await Future.delayed(const Duration(seconds: 1));

    final token = 'sim_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomString(12)}';

    return InitiatePaymentResult(
      paymentUrl: '${PaymeeConfig.appUrl}/payment/simulate?token=$token',
      token: token,
      paymentId: 'SIM_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  static Future<PaymentStatusResult> simulatePaymentSuccess(String token) async {
    // Simuler un délai réseau
    await Future.delayed(const Duration(milliseconds: 500));

    return PaymentStatusResult(
      success: true,
      transactionId: 'TXN_${DateTime.now().millisecondsSinceEpoch}',
      amount: 100,
      paymentDate: DateTime.now().toIso8601String(),
    );
  }

  // ============================================
  // Price Calculation
  // ============================================

  static Map<String, double> calculateDiscount(
      double originalPrice,
      Promotion promotion,
      ) {
    double discountAmount = 0;

    switch (promotion.discountType) {
      case DiscountType.percentage:
        discountAmount = (originalPrice * (promotion.discountValue ?? 0) / 100).roundToDouble();
        break;
      case DiscountType.fixed:
        discountAmount = (promotion.discountValue ?? 0) < originalPrice
            ? promotion.discountValue ?? 0
            : originalPrice;
        break;
      case DiscountType.free:
        discountAmount = originalPrice;
        break;
    }

    final finalPrice = (originalPrice - discountAmount).clamp(0.0, double.infinity);

    return {
      'discountAmount': discountAmount,
      'finalPrice': finalPrice,
    };
  }

  static Map<String, double> calculateCartTotal(
      List<Course> courses, {
        Promotion? promotion,
      }) {
    final subtotal = courses.fold<double>(
      0,
          (sum, course) => sum + (course.price ?? 0),
    );

    if (promotion == null) {
      return {
        'subtotal': subtotal,
        'discountAmount': 0.0,
        'total': subtotal,
      };
    }

    // Check if promotion applies to these courses
    final applicableCourses = courses.where((course) {
      if (promotion.appliesTo == 'all') return true;
      if (promotion.appliesTo == 'paid') return course.type == CourseType.paid;
      if (promotion.appliesTo == 'specific') {
        return promotion.courseIds?.contains(course.id) ?? false;
      }
      return false;
    }).toList();

    final applicableSubtotal = applicableCourses.fold<double>(
      0,
          (sum, course) => sum + (course.price ?? 0),
    );

    final discountResult = calculateDiscount(applicableSubtotal, promotion);
    final discountAmount = discountResult['discountAmount']!;
    final total = (subtotal - discountAmount).clamp(0.0, double.infinity);

    return {
      'subtotal': subtotal,
      'discountAmount': discountAmount,
      'total': total,
    };
  }

  // ============================================
  // Utilitaires
  // ============================================

  // Vérifier si Paymee est configuré
  bool isConfigured() {
    return PaymeeConfig.apiKey.isNotEmpty && PaymeeConfig.vendorId.isNotEmpty;
  }

  // Obtenir le mode actuel
  String getMode() {
    return PaymeeConfig.useSandbox ? 'Sandbox' : 'Production';
  }

  // Helper method pour générer des chaînes aléatoires
  static String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    final randomStr = List.generate(length, (i) => chars[(random + i) % chars.length]).join();
    return randomStr;
  }

  // Format du prix
  static String formatPrice(double price) {
    return '${price.toStringAsFixed(2)} TND';
  }

  // Calculer le prix après promotion
  static double calculateFinalPrice(double price, Promotion? promotion) {
    if (promotion == null) return price;

    final discount = calculateDiscount(price, promotion);
    return discount['finalPrice'] ?? price;
  }
}