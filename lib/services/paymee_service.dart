import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/course_model.dart';
import '../models/promotion_model.dart';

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
  // Configuration - À modifier selon votre environnement
  static const bool _useSandbox = true; // false pour production

  static const String _sandboxUrl = 'https://sandbox.paymee.tn/api/v2';
  static const String _productionUrl = 'https://app.paymee.tn/api/v2';

  // TODO: Remplacez par vos vraies clés
  static const String _apiKey = 'YOUR_PAYMEE_API_KEY';
  static const String _vendorId = 'YOUR_PAYMEE_VENDOR_ID';

  // TODO: Remplacez par votre URL d'application
  static const String _appUrl = 'https://your-app-url.com';

  String get _baseUrl => _useSandbox ? _sandboxUrl : _productionUrl;

  // ============================================
  // Payment Initialization
  // ============================================

  Future<InitiatePaymentResult> initiatePayment(
      InitiatePaymentParams params,
      ) async {
    try {
      // Generate unique order ID
      final orderId = 'LMS_${params.userId}_${DateTime.now().millisecondsSinceEpoch}';

      // Parse name into first/last
      final nameParts = params.userName.split(' ');
      final firstName = nameParts.isNotEmpty ? nameParts[0] : 'User';
      final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : 'LMS';

      // Build course titles
      final courseTitles = params.courses.map((c) => c.title).join(', ');
      final note = 'Achat de ${params.courses.length} cours: $courseTitles';

      // Build request
      final request = PaymeeInitRequest(
        vendor: _vendorId,
        amount: params.totalAmount,
        note: note,
        firstName: firstName,
        lastName: lastName,
        email: params.userEmail,
        returnUrl: '$_appUrl/checkout/success',
        cancelUrl: '$_appUrl/checkout/cancel',
        webhookUrl: 'https://example.com', // TODO: Configure webhook
        orderId: orderId,
      );

      final response = await http.post(
        Uri.parse('$_baseUrl/payments/create'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Token $_apiKey',
        },
        body: jsonEncode(request.toJson()),
      );

      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Payment initialization failed: ${response.reasonPhrase}');
      }

      final data = PaymeeInitResponse.fromJson(jsonDecode(response.body));

      if (!data.status) {
        throw Exception(data.message.isNotEmpty ? data.message : 'Payment initialization failed');
      }

      return InitiatePaymentResult(
        paymentUrl: data.data.paymentUrl,
        token: data.data.token,
        paymentId: orderId,
      );
    } catch (e) {
      // Remove print in production - use proper logging
      if (_useSandbox) {
        print('Paymee initialization error: $e');
      }
      rethrow;
    }
  }

  // ============================================
  // Payment Status Check
  // ============================================

  Future<PaymentStatusResult> checkPaymentStatus(String token) async {
    try {
      final response = await http.get(
        Uri.parse('$_baseUrl/payments/$token/check'),
        headers: {
          'Authorization': 'Token $_apiKey',
        },
      );

      if (response.statusCode != 200) {
        throw Exception('Payment status check failed: ${response.reasonPhrase}');
      }

      final data = PaymeeCheckResponse.fromJson(jsonDecode(response.body));

      return PaymentStatusResult(
        success: data.data.paymentStatus,
        transactionId: data.data.transactionId ?? '',
        amount: data.data.amount,
        paymentDate: data.data.paymentDate ?? '',
      );
    } catch (e) {
      // Remove print in production - use proper logging
      if (_useSandbox) {
        print('Paymee status check error: $e');
      }
      return PaymentStatusResult(
        success: false,
        error: e.toString(),
      );
    }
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
  // Payment Simulation (for development)
  // ============================================

  static Future<InitiatePaymentResult> simulatePayment(
      InitiatePaymentParams params,
      ) async {
    // Simulate network delay
    await Future.delayed(const Duration(seconds: 1));

    final token = 'sim_${DateTime.now().millisecondsSinceEpoch}_${_generateRandomString(9)}';

    return InitiatePaymentResult(
      paymentUrl: '$_appUrl/checkout/simulate?token=$token',
      token: token,
      paymentId: 'SIM_${DateTime.now().millisecondsSinceEpoch}',
    );
  }

  static Future<PaymentStatusResult> simulatePaymentSuccess(String token) async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));

    return PaymentStatusResult(
      success: true,
      transactionId: 'TXN_${DateTime.now().millisecondsSinceEpoch}',
      amount: 100,
      paymentDate: DateTime.now().toIso8601String(),
    );
  }

  // Helper method
  static String _generateRandomString(int length) {
    const chars = 'abcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().millisecondsSinceEpoch;
    return List.generate(length, (i) => chars[(random + i) % chars.length]).join();
  }
}