import 'package:cloud_firestore/cloud_firestore.dart';

// ============================================
// Query Options
// ============================================

enum WhereOperator {
  isEqualTo,
  isNotEqualTo,
  isLessThan,
  isLessThanOrEqualTo,
  isGreaterThan,
  isGreaterThanOrEqualTo,
  arrayContains,
  arrayContainsAny,
  whereIn,
  whereNotIn,
}

class QueryFilter {
  final String field;
  final WhereOperator operator;
  final dynamic value;

  QueryFilter({
    required this.field,
    required this.operator,
    required this.value,
  });
}

class QueryOptions {
  final List<QueryFilter>? filters;
  final String? orderByField;
  final bool descending;
  final int? limitCount;
  final DocumentSnapshot? startAfterDoc;

  QueryOptions({
    this.filters,
    this.orderByField,
    this.descending = false,
    this.limitCount,
    this.startAfterDoc,
  });
}

// ============================================
// Database Service
// ============================================

class DbService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ============================================
  // Generic CRUD Operations
  // ============================================

  /// Get a single document
  Future<Map<String, dynamic>?> getDocument(
      String collectionName,
      String documentId,
      ) async {
    try {
      final docRef = _db.collection(collectionName).doc(documentId);
      final docSnap = await docRef.get();

      if (!docSnap.exists) {
        return null;
      }

      return {
        'id': docSnap.id,
        ...docSnap.data()!,
      };
    } catch (e) {
      rethrow;
    }
  }

  /// Get multiple documents with query options
  Future<List<Map<String, dynamic>>> getDocuments(
      String collectionName, {
        QueryOptions? options,
      }) async {
    try {
      Query query = _db.collection(collectionName);

      // Apply filters
      if (options?.filters != null) {
        for (final filter in options!.filters!) {
          query = _applyFilter(query, filter);
        }
      }

      // Apply order by
      if (options?.orderByField != null) {
        query = query.orderBy(
          options!.orderByField!,
          descending: options.descending,
        );
      }

      // Apply limit
      if (options?.limitCount != null) {
        query = query.limit(options!.limitCount!);
      }

      // Apply pagination
      if (options?.startAfterDoc != null) {
        query = query.startAfterDocument(options!.startAfterDoc!);
      }

      final querySnapshot = await query.get();

      return querySnapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();
    } catch (e) {
      rethrow;
    }
  }

  /// Create a document
  Future<String> createDocument(
      String collectionName,
      Map<String, dynamic> data, {
        String? customId,
      }) async {
    try {
      final docRef = customId != null
          ? _db.collection(collectionName).doc(customId)
          : _db.collection(collectionName).doc();

      await docRef.set({
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  /// Update a document
  Future<void> updateDocument(
      String collectionName,
      String documentId,
      Map<String, dynamic> data,
      ) async {
    try {
      final docRef = _db.collection(collectionName).doc(documentId);

      await docRef.update({
        ...data,
        'updatedAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      rethrow;
    }
  }

  /// Delete a document
  Future<void> deleteDocument(
      String collectionName,
      String documentId,
      ) async {
    try {
      final docRef = _db.collection(collectionName).doc(documentId);
      await docRef.delete();
    } catch (e) {
      rethrow;
    }
  }

  /// Batch update multiple documents
  Future<void> batchUpdate(
      String collectionName,
      List<Map<String, dynamic>> updates,
      ) async {
    try {
      final batch = _db.batch();

      for (final update in updates) {
        final docRef = _db.collection(collectionName).doc(update['id']);
        final data = Map<String, dynamic>.from(update);
        data.remove('id');

        batch.update(docRef, {
          ...data,
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }

      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }

  /// Batch delete multiple documents
  Future<void> batchDelete(
      String collectionName,
      List<String> documentIds,
      ) async {
    try {
      final batch = _db.batch();

      for (final id in documentIds) {
        final docRef = _db.collection(collectionName).doc(id);
        batch.delete(docRef);
      }

      await batch.commit();
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // Query Builders
  // ============================================

  /// Build paginated query
  Query buildPaginatedQuery(
      String collectionName,
      int pageSize, {
        DocumentSnapshot? lastDoc,
      }) {
    Query query = _db.collection(collectionName)
        .orderBy('createdAt', descending: true)
        .limit(pageSize);

    if (lastDoc != null) {
      query = query.startAfterDocument(lastDoc);
    }

    return query;
  }

  /// Execute paginated query
  Future<List<Map<String, dynamic>>> executePaginatedQuery(
      Query query,
      ) async {
    try {
      final querySnapshot = await query.get();

      return querySnapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // Subcollection Helpers
  // ============================================

  /// Get subcollection documents
  Future<List<Map<String, dynamic>>> getSubcollectionDocuments(
      String parentCollection,
      String parentId,
      String subcollectionName, {
        QueryOptions? options,
      }) async {
    try {
      Query query = _db
          .collection(parentCollection)
          .doc(parentId)
          .collection(subcollectionName);

      // Apply filters
      if (options?.filters != null) {
        for (final filter in options!.filters!) {
          query = _applyFilter(query, filter);
        }
      }

      // Apply order by
      if (options?.orderByField != null) {
        query = query.orderBy(
          options!.orderByField!,
          descending: options.descending,
        );
      }

      // Apply limit
      if (options?.limitCount != null) {
        query = query.limit(options!.limitCount!);
      }

      final querySnapshot = await query.get();

      return querySnapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();
    } catch (e) {
      rethrow;
    }
  }

  /// Create subcollection document
  Future<String> createSubcollectionDocument(
      String parentCollection,
      String parentId,
      String subcollectionName,
      Map<String, dynamic> data, {
        String? customId,
      }) async {
    try {
      final parentRef = _db.collection(parentCollection).doc(parentId);
      final subColRef = parentRef.collection(subcollectionName);

      final docRef = customId != null
          ? subColRef.doc(customId)
          : subColRef.doc();

      await docRef.set({
        ...data,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return docRef.id;
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // Stream Helpers
  // ============================================

  /// Stream a single document
  Stream<Map<String, dynamic>?> streamDocument(
      String collectionName,
      String documentId,
      ) {
    return _db
        .collection(collectionName)
        .doc(documentId)
        .snapshots()
        .map((doc) {
      if (!doc.exists) {
        return null;
      }
      return {
        'id': doc.id,
        ...doc.data()!,
      };
    });
  }

  /// Stream collection with query options
  Stream<List<Map<String, dynamic>>> streamDocuments(
      String collectionName, {
        QueryOptions? options,
      }) {
    Query query = _db.collection(collectionName);

    // Apply filters
    if (options?.filters != null) {
      for (final filter in options!.filters!) {
        query = _applyFilter(query, filter);
      }
    }

    // Apply order by
    if (options?.orderByField != null) {
      query = query.orderBy(
        options!.orderByField!,
        descending: options.descending,
      );
    }

    // Apply limit
    if (options?.limitCount != null) {
      query = query.limit(options!.limitCount!);
    }

    return query.snapshots().map((snapshot) {
      return snapshot.docs.map((doc) {
        return {
          'id': doc.id,
          ...doc.data() as Map<String, dynamic>,
        };
      }).toList();
    });
  }

  // ============================================
  // Helper Methods
  // ============================================

  /// Apply filter to query
  Query _applyFilter(Query query, QueryFilter filter) {
    switch (filter.operator) {
      case WhereOperator.isEqualTo:
        return query.where(filter.field, isEqualTo: filter.value);
      case WhereOperator.isNotEqualTo:
        return query.where(filter.field, isNotEqualTo: filter.value);
      case WhereOperator.isLessThan:
        return query.where(filter.field, isLessThan: filter.value);
      case WhereOperator.isLessThanOrEqualTo:
        return query.where(filter.field, isLessThanOrEqualTo: filter.value);
      case WhereOperator.isGreaterThan:
        return query.where(filter.field, isGreaterThan: filter.value);
      case WhereOperator.isGreaterThanOrEqualTo:
        return query.where(filter.field, isGreaterThanOrEqualTo: filter.value);
      case WhereOperator.arrayContains:
        return query.where(filter.field, arrayContains: filter.value);
      case WhereOperator.arrayContainsAny:
        return query.where(filter.field, arrayContainsAny: filter.value);
      case WhereOperator.whereIn:
        return query.where(filter.field, whereIn: filter.value);
      case WhereOperator.whereNotIn:
        return query.where(filter.field, whereNotIn: filter.value);
    }
  }

  /// Get Firestore instance (for advanced operations)
  FirebaseFirestore get instance => _db;
}