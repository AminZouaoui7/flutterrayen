import 'package:cloud_firestore/cloud_firestore.dart';

enum DiscountType {
  percentage,
  fixed,
  free,
}

class Promotion {
  final String id;
  final String code;
  final String name;
  final String? description;
  final DiscountType discountType;
  final double? discountValue;
  final String appliesTo; // 'all', 'paid', 'specific'
  final List<String>? courseIds;
  final DateTime? startDate;
  final DateTime? endDate;
  final int? maxUses;
  final int? usedCount;
  final bool active;
  final DateTime createdAt;
  final DateTime updatedAt;

  Promotion({
    required this.id,
    required this.code,
    required this.name,
    this.description,
    required this.discountType,
    this.discountValue,
    required this.appliesTo,
    this.courseIds,
    this.startDate,
    this.endDate,
    this.maxUses,
    this.usedCount,
    required this.active,
    required this.createdAt,
    required this.updatedAt,
  });

  factory Promotion.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Promotion(
      id: doc.id,
      code: data['code'] ?? '',
      name: data['name'] ?? '',
      description: data['description'],
      discountType: _parseDiscountType(data['discountType']),
      discountValue: _parseDouble(data['discountValue']),
      appliesTo: data['appliesTo'] ?? 'all',
      courseIds: data['courseIds'] != null
          ? List<String>.from(data['courseIds'])
          : null,
      startDate: (data['startDate'] as Timestamp?)?.toDate(),
      endDate: (data['endDate'] as Timestamp?)?.toDate(),
      maxUses: data['maxUses'],
      usedCount: data['usedCount'] ?? 0,
      active: data['active'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  static DiscountType _parseDiscountType(dynamic type) {
    if (type is String) {
      switch (type.toLowerCase()) {
        case 'percentage':
          return DiscountType.percentage;
        case 'fixed':
          return DiscountType.fixed;
        case 'free':
          return DiscountType.free;
        default:
          return DiscountType.percentage;
      }
    }
    return DiscountType.percentage;
  }

  static double? _parseDouble(dynamic value) {
    if (value == null) return null;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'code': code,
      'name': name,
      if (description != null) 'description': description,
      'discountType': discountType.name,
      if (discountValue != null) 'discountValue': discountValue,
      'appliesTo': appliesTo,
      if (courseIds != null) 'courseIds': courseIds,
      if (startDate != null) 'startDate': Timestamp.fromDate(startDate!),
      if (endDate != null) 'endDate': Timestamp.fromDate(endDate!),
      if (maxUses != null) 'maxUses': maxUses,
      'usedCount': usedCount ?? 0,
      'active': active,
    };
  }

  /// Check if promotion is currently valid
  bool isValid() {
    if (!active) return false;

    final now = DateTime.now();

    // Check start date
    if (startDate != null && now.isBefore(startDate!)) {
      return false;
    }

    // Check end date
    if (endDate != null && now.isAfter(endDate!)) {
      return false;
    }

    // Check max uses
    if (maxUses != null && (usedCount ?? 0) >= maxUses!) {
      return false;
    }

    return true;
  }

  /// Check if promotion applies to a specific course
  bool appliesToCourse(String courseId) {
    if (appliesTo == 'all') return true;
    if (appliesTo == 'specific') {
      return courseIds?.contains(courseId) ?? false;
    }
    return false;
  }

  Promotion copyWith({
    String? id,
    String? code,
    String? name,
    String? description,
    DiscountType? discountType,
    double? discountValue,
    String? appliesTo,
    List<String>? courseIds,
    DateTime? startDate,
    DateTime? endDate,
    int? maxUses,
    int? usedCount,
    bool? active,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Promotion(
      id: id ?? this.id,
      code: code ?? this.code,
      name: name ?? this.name,
      description: description ?? this.description,
      discountType: discountType ?? this.discountType,
      discountValue: discountValue ?? this.discountValue,
      appliesTo: appliesTo ?? this.appliesTo,
      courseIds: courseIds ?? this.courseIds,
      startDate: startDate ?? this.startDate,
      endDate: endDate ?? this.endDate,
      maxUses: maxUses ?? this.maxUses,
      usedCount: usedCount ?? this.usedCount,
      active: active ?? this.active,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}