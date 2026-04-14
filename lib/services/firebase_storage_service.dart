import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class FirebaseStorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  Future<String> uploadRequirementAttachment(
      String userId, String requirementId, File file) async {
    try {
      final String fileName =
          '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';
      final Reference ref = _storage
          .ref('users/$userId/requirements/$requirementId/$fileName');

      final UploadTask uploadTask = ref.putFile(file);
      final TaskSnapshot snapshot = await uploadTask;
      final String downloadUrl = await snapshot.ref.getDownloadURL();

      return downloadUrl;
    } catch (e) {
      throw Exception('Failed to upload file: $e');
    }
  }

  Future<void> deleteAttachment(String fileUrl) async {
    try {
      final Reference ref = _storage.refFromURL(fileUrl);
      await ref.delete();
    } catch (e) {
      throw Exception('Failed to delete file: $e');
    }
  }

  // Optional: Get file size or metadata
  Future<FileMetadata> getFileMetadata(String fileUrl) async {
    try {
      final Reference ref = _storage.refFromURL(fileUrl);
      final FullMetadata metadata = await ref.getMetadata();
      return FileMetadata(
        size: metadata.size,
        contentType: metadata.contentType,
        updated: metadata.updated,
      );
    } catch (e) {
      throw Exception('Failed to get file metadata: $e');
    }
  }
}

// Helper class for file metadata
class FileMetadata {
  final int? size;
  final String? contentType;
  final DateTime? updated;

  FileMetadata({
    this.size,
    this.contentType,
    this.updated,
  });

  String get formattedSize {
    if (size == null) return 'Unknown';
    if (size! < 1024) return '$size B';
    if (size! < 1048576) return '${(size! / 1024).toStringAsFixed(1)} KB';
    return '${(size! / 1048576).toStringAsFixed(1)} MB';
  }
}