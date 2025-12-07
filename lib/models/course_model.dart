import 'package:cloud_firestore/cloud_firestore.dart';

enum CourseType {
  free,
  paid,
}

enum CourseLevel {
  beginner,
  intermediate,
  advanced,
}

enum CourseStatus {
  draft,
  published,
  archived,
}

class Course {
  final String id;
  final String title;
  final String description;
  final String? thumbnailUrl;
  final CourseType type;
  final double? price;
  final CourseLevel level;
  final CourseStatus status;
  final String teacherId;
  final String? teacherName;
  final String? teacherAvatar;
  final String? category;
  final List<String>? tags;
  final int? duration; // in minutes
  final int? lessonsCount;
  final int? enrolledCount;
  final double? rating;
  final int? reviewsCount;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? publishedAt;

  Course({
    required this.id,
    required this.title,
    required this.description,
    this.thumbnailUrl,
    required this.type,
    this.price,
    required this.level,
    required this.status,
    required this.teacherId,
    this.teacherName,
    this.teacherAvatar,
    this.category,
    this.tags,
    this.duration,
    this.lessonsCount,
    this.enrolledCount,
    this.rating,
    this.reviewsCount,
    required this.createdAt,
    required this.updatedAt,
    this.publishedAt,
  });

  factory Course.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return Course(
      id: doc.id,
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      thumbnailUrl: data['thumbnailUrl'],
      type: _parseCourseType(data['type']),
      price: _parseDouble(data['price']),
      level: _parseCourseLevel(data['level']),
      status: _parseCourseStatus(data['status']),
      teacherId: data['teacherId'] ?? '',
      teacherName: data['teacherName'],
      teacherAvatar: data['teacherAvatar'],
      category: data['category'],
      tags: data['tags'] != null ? List<String>.from(data['tags']) : null,
      duration: data['duration'],
      lessonsCount: data['lessonsCount'],
      enrolledCount: data['enrolledCount'] ?? 0,
      rating: _parseDouble(data['rating']),
      reviewsCount: data['reviewsCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      publishedAt: (data['publishedAt'] as Timestamp?)?.toDate(),
    );
  }

  // Nouvelle méthode fromMap
  factory Course.fromMap(Map<String, dynamic> data, {String? id}) {
    return Course(
      id: id ?? data['id'] ?? '',
      title: data['title'] ?? '',
      description: data['description'] ?? '',
      thumbnailUrl: data['thumbnailUrl'],
      type: _parseCourseType(data['type']),
      price: _parseDouble(data['price']),
      level: _parseCourseLevel(data['level']),
      status: _parseCourseStatus(data['status']),
      teacherId: data['teacherId'] ?? '',
      teacherName: data['teacherName'],
      teacherAvatar: data['teacherAvatar'],
      category: data['category'],
      tags: data['tags'] != null ? List<String>.from(data['tags']) : null,
      duration: data['duration'],
      lessonsCount: data['lessonsCount'],
      enrolledCount: data['enrolledCount'] ?? 0,
      rating: _parseDouble(data['rating']),
      reviewsCount: data['reviewsCount'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      publishedAt: (data['publishedAt'] as Timestamp?)?.toDate(),
    );
  }

  static CourseType _parseCourseType(dynamic type) {
    if (type is String) {
      switch (type.toLowerCase()) {
        case 'paid':
          return CourseType.paid;
        case 'free':
        default:
          return CourseType.free;
      }
    }
    return CourseType.free;
  }

  static CourseLevel _parseCourseLevel(dynamic level) {
    if (level is String) {
      switch (level.toLowerCase()) {
        case 'beginner':
          return CourseLevel.beginner;
        case 'intermediate':
          return CourseLevel.intermediate;
        case 'advanced':
          return CourseLevel.advanced;
        default:
          return CourseLevel.beginner;
      }
    }
    return CourseLevel.beginner;
  }

  static CourseStatus _parseCourseStatus(dynamic status) {
    if (status is String) {
      switch (status.toLowerCase()) {
        case 'published':
          return CourseStatus.published;
        case 'archived':
          return CourseStatus.archived;
        case 'draft':
        default:
          return CourseStatus.draft;
      }
    }
    return CourseStatus.draft;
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
      'title': title,
      'description': description,
      if (thumbnailUrl != null) 'thumbnailUrl': thumbnailUrl,
      'type': type.name,
      if (price != null) 'price': price,
      'level': level.name,
      'status': status.name,
      'teacherId': teacherId,
      if (teacherName != null) 'teacherName': teacherName,
      if (teacherAvatar != null) 'teacherAvatar': teacherAvatar,
      if (category != null) 'category': category,
      if (tags != null) 'tags': tags,
      if (duration != null) 'duration': duration,
      if (lessonsCount != null) 'lessonsCount': lessonsCount,
      'enrolledCount': enrolledCount ?? 0,
      if (rating != null) 'rating': rating,
      'reviewsCount': reviewsCount ?? 0,
      if (publishedAt != null) 'publishedAt': Timestamp.fromDate(publishedAt!),
    };
  }

  Course copyWith({
    String? id,
    String? title,
    String? description,
    String? thumbnailUrl,
    CourseType? type,
    double? price,
    CourseLevel? level,
    CourseStatus? status,
    String? teacherId,
    String? teacherName,
    String? teacherAvatar,
    String? category,
    List<String>? tags,
    int? duration,
    int? lessonsCount,
    int? enrolledCount,
    double? rating,
    int? reviewsCount,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? publishedAt,
  }) {
    return Course(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      thumbnailUrl: thumbnailUrl ?? this.thumbnailUrl,
      type: type ?? this.type,
      price: price ?? this.price,
      level: level ?? this.level,
      status: status ?? this.status,
      teacherId: teacherId ?? this.teacherId,
      teacherName: teacherName ?? this.teacherName,
      teacherAvatar: teacherAvatar ?? this.teacherAvatar,
      category: category ?? this.category,
      tags: tags ?? this.tags,
      duration: duration ?? this.duration,
      lessonsCount: lessonsCount ?? this.lessonsCount,
      enrolledCount: enrolledCount ?? this.enrolledCount,
      rating: rating ?? this.rating,
      reviewsCount: reviewsCount ?? this.reviewsCount,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      publishedAt: publishedAt ?? this.publishedAt,
    );
  }
}