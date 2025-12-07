import 'dart:io';
import 'dart:typed_data';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:uuid/uuid.dart';

// ============================================
// Types
// ============================================

enum UploadState {
  running,
  paused,
  success,
  canceled,
  error,
}

class UploadProgress {
  final int bytesTransferred;
  final int totalBytes;
  final double progress;
  final UploadState state;

  UploadProgress({
    required this.bytesTransferred,
    required this.totalBytes,
    required this.progress,
    required this.state,
  });
}

class UploadResult {
  final String storagePath;
  final String downloadUrl;
  final String fileName;
  final int fileSize;
  final String contentType;

  UploadResult({
    required this.storagePath,
    required this.downloadUrl,
    required this.fileName,
    required this.fileSize,
    required this.contentType,
  });
}

typedef ProgressCallback = void Function(UploadProgress progress);

// ============================================
// Storage Service
// ============================================

class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final Uuid _uuid = const Uuid();

  // ============================================
  // File Upload
  // ============================================

  Future<UploadResult> uploadFile(
      File file,
      String path, {
        ProgressCallback? onProgress,
        String? originalFileName,
      }) async {
    try {
      // Generate unique filename
      final fileExtension = file.path.split('.').last;
      final fileName = '${_uuid.v4()}.$fileExtension';
      final storagePath = '$path/$fileName';
      final storageRef = _storage.ref().child(storagePath);

      // Get file size and content type
      final fileSize = await file.length();
      final contentType = _getContentType(fileExtension);

      // Set metadata
      final metadata = SettableMetadata(
        contentType: contentType,
        customMetadata: {
          'originalName': originalFileName ?? file.path.split('/').last,
          'uploadedAt': DateTime.now().toIso8601String(),
        },
      );

      // Start upload
      final uploadTask = storageRef.putFile(file, metadata);

      // Listen to progress
      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(UploadProgress(
            bytesTransferred: snapshot.bytesTransferred,
            totalBytes: snapshot.totalBytes,
            progress: progress,
            state: _mapTaskState(snapshot.state),
          ));
        });
      }

      // Wait for completion
      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return UploadResult(
        storagePath: storagePath,
        downloadUrl: downloadUrl,
        fileName: fileName,
        fileSize: fileSize,
        contentType: contentType,
      );
    } catch (e) {
      rethrow;
    }
  }

  // Upload from bytes (useful for web)
  Future<UploadResult> uploadBytes(
      Uint8List bytes,
      String path,
      String fileName, {
        ProgressCallback? onProgress,
        String? contentType,
      }) async {
    try {
      final fileExtension = fileName.split('.').last;
      final uniqueFileName = '${_uuid.v4()}.$fileExtension';
      final storagePath = '$path/$uniqueFileName';
      final storageRef = _storage.ref().child(storagePath);

      final metadata = SettableMetadata(
        contentType: contentType ?? _getContentType(fileExtension),
        customMetadata: {
          'originalName': fileName,
          'uploadedAt': DateTime.now().toIso8601String(),
        },
      );

      final uploadTask = storageRef.putData(bytes, metadata);

      // Listen to progress
      if (onProgress != null) {
        uploadTask.snapshotEvents.listen((TaskSnapshot snapshot) {
          final progress = snapshot.bytesTransferred / snapshot.totalBytes;
          onProgress(UploadProgress(
            bytesTransferred: snapshot.bytesTransferred,
            totalBytes: snapshot.totalBytes,
            progress: progress,
            state: _mapTaskState(snapshot.state),
          ));
        });
      }

      final snapshot = await uploadTask;
      final downloadUrl = await snapshot.ref.getDownloadURL();

      return UploadResult(
        storagePath: storagePath,
        downloadUrl: downloadUrl,
        fileName: uniqueFileName,
        fileSize: bytes.length,
        contentType: contentType ?? _getContentType(fileExtension),
      );
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // Specialized Uploads
  // ============================================

  Future<UploadResult> uploadVideo(
      File file,
      String courseId,
      String moduleId, {
        ProgressCallback? onProgress,
      }) async {
    final path = 'courses/$courseId/modules/$moduleId/videos';
    return uploadFile(file, path, onProgress: onProgress);
  }

  Future<UploadResult> uploadPdf(
      File file,
      String courseId,
      String moduleId, {
        ProgressCallback? onProgress,
      }) async {
    final path = 'courses/$courseId/modules/$moduleId/pdfs';
    return uploadFile(file, path, onProgress: onProgress);
  }

  Future<UploadResult> uploadAvatar(
      File file,
      String userId, {
        ProgressCallback? onProgress,
      }) async {
    final path = 'users/$userId/avatars';
    return uploadFile(file, path, onProgress: onProgress);
  }

  Future<UploadResult> uploadCourseThumbnail(
      File file,
      String courseId, {
        ProgressCallback? onProgress,
      }) async {
    final path = 'courses/$courseId/thumbnails';
    return uploadFile(file, path, onProgress: onProgress);
  }

  Future<UploadResult> uploadCertificate(
      Uint8List pdfBytes,
      String userId,
      String courseId,
      ) async {
    final fileName = 'certificate_${courseId}_${DateTime.now().millisecondsSinceEpoch}.pdf';
    final storagePath = 'certificates/$userId/$fileName';
    final storageRef = _storage.ref().child(storagePath);

    final metadata = SettableMetadata(
      contentType: 'application/pdf',
      customMetadata: {
        'userId': userId,
        'courseId': courseId,
        'generatedAt': DateTime.now().toIso8601String(),
      },
    );

    final uploadTask = storageRef.putData(pdfBytes, metadata);
    final snapshot = await uploadTask;
    final downloadUrl = await snapshot.ref.getDownloadURL();

    return UploadResult(
      storagePath: storagePath,
      downloadUrl: downloadUrl,
      fileName: fileName,
      fileSize: pdfBytes.length,
      contentType: 'application/pdf',
    );
  }

  // ============================================
  // File Deletion
  // ============================================

  Future<void> deleteFile(String storagePath) async {
    try {
      final storageRef = _storage.ref().child(storagePath);
      await storageRef.delete();
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // URL Helpers
  // ============================================

  Future<String> getFileUrl(String storagePath) async {
    try {
      final storageRef = _storage.ref().child(storagePath);
      return await storageRef.getDownloadURL();
    } catch (e) {
      rethrow;
    }
  }

  // ============================================
  // Validation
  // ============================================

  bool validateFileSize(File file, int maxSizeBytes) {
    return file.lengthSync() <= maxSizeBytes;
  }

  bool validateFileSizeBytes(int fileSize, int maxSizeBytes) {
    return fileSize <= maxSizeBytes;
  }

  bool validateFileType(String fileName, List<String> allowedTypes) {
    final extension = fileName.split('.').last.toLowerCase();
    return allowedTypes.any((type) => type.contains(extension));
  }

  // Allowed types
  static const allowedVideoTypes = [
    'video/mp4',
    'video/webm',
    'video/ogg',
    'video/quicktime',
  ];

  static const allowedPdfTypes = ['application/pdf'];

  static const allowedImageTypes = [
    'image/jpeg',
    'image/png',
    'image/gif',
    'image/webp',
  ];

  // ============================================
  // Helper Methods
  // ============================================

  String _getContentType(String extension) {
    switch (extension.toLowerCase()) {
      case 'mp4':
        return 'video/mp4';
      case 'webm':
        return 'video/webm';
      case 'ogg':
        return 'video/ogg';
      case 'mov':
        return 'video/quicktime';
      case 'pdf':
        return 'application/pdf';
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'gif':
        return 'image/gif';
      case 'webp':
        return 'image/webp';
      default:
        return 'application/octet-stream';
    }
  }

  UploadState _mapTaskState(TaskState state) {
    switch (state) {
      case TaskState.running:
        return UploadState.running;
      case TaskState.paused:
        return UploadState.paused;
      case TaskState.success:
        return UploadState.success;
      case TaskState.canceled:
        return UploadState.canceled;
      case TaskState.error:
        return UploadState.error;
    }
  }
}