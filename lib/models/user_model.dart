import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole {
  student,
  teacher,
  admin,
}

class UserFlags {
  final bool emailVerified;
  final bool canCreateCourse;
  final bool canReview;
  final bool canMessage;

  UserFlags({
    required this.emailVerified,
    required this.canCreateCourse,
    required this.canReview,
    required this.canMessage,
  });

  factory UserFlags.fromMap(Map<String, dynamic> map) {
    return UserFlags(
      emailVerified: map['emailVerified'] ?? false,
      canCreateCourse: map['canCreateCourse'] ?? false,
      canReview: map['canReview'] ?? true,
      canMessage: map['canMessage'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'emailVerified': emailVerified,
      'canCreateCourse': canCreateCourse,
      'canReview': canReview,
      'canMessage': canMessage,
    };
  }
}

class UserModel {
  final String id;
  final String email;
  final String displayName;
  final UserRole role;
  final String? avatarUrl;
  final bool blocked;
  final UserFlags flags;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? lastLoginAt;

  UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    this.avatarUrl,
    required this.blocked,
    required this.flags,
    required this.createdAt,
    required this.updatedAt,
    this.lastLoginAt,
  });

  factory UserModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return UserModel(
      id: doc.id,
      email: data['email'] ?? '',
      displayName: data['displayName'] ?? '',
      role: _parseRole(data['role']),
      avatarUrl: data['avatarUrl'],
      blocked: data['blocked'] ?? false,
      flags: UserFlags.fromMap(data['flags'] ?? {}),
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      lastLoginAt: (data['lastLoginAt'] as Timestamp?)?.toDate(),
    );
  }

  static UserRole _parseRole(dynamic role) {
    if (role is String) {
      switch (role.toLowerCase()) {
        case 'admin':
          return UserRole.admin;
        case 'teacher':
          return UserRole.teacher;
        case 'student':
        default:
          return UserRole.student;
      }
    }
    return UserRole.student;
  }

  Map<String, dynamic> toMap() {
    return {
      'email': email,
      'displayName': displayName,
      'role': role.name,
      if (avatarUrl != null) 'avatarUrl': avatarUrl,
      'blocked': blocked,
      'flags': flags.toMap(),
    };
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? displayName,
    UserRole? role,
    String? avatarUrl,
    bool? blocked,
    UserFlags? flags,
    DateTime? createdAt,
    DateTime? updatedAt,
    DateTime? lastLoginAt,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      role: role ?? this.role,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      blocked: blocked ?? this.blocked,
      flags: flags ?? this.flags,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      lastLoginAt: lastLoginAt ?? this.lastLoginAt,
    );
  }
}