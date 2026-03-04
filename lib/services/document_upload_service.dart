import 'dart:io';
import 'dart:typed_data';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_manager.dart';

class DocumentFile {
  final String fieldName;
  final String fileName;
  final Uint8List bytes;
  final String mimeType;

  DocumentFile({
    required this.fieldName,
    required this.fileName,
    required this.bytes,
    required this.mimeType,
  });
}

class DocumentUploadResult {
  final bool success;
  final String message;
  final int uploadedCount;
  final List<String> uploadedFields;

  DocumentUploadResult({
    required this.success,
    required this.message,
    this.uploadedCount = 0,
    this.uploadedFields = const [],
  });
}

class DocumentUploadService {
  static String? _getCookie() => AuthManager.getAuthCookie();

  /// Upload multiple document files in a single request
  static Future<DocumentUploadResult> uploadDocuments(
    List<DocumentFile> files,
    void Function(double progress)? onProgress,
  ) async {
    try {
      final cookie = _getCookie();
      if (cookie == null) {
        return DocumentUploadResult(success: false, message: 'Not authenticated');
      }

      if (files.isEmpty) {
        return DocumentUploadResult(success: false, message: 'No files selected');
      }

      onProgress?.call(0.1); // Start progress

      final uri = Uri.parse(ApiConfig.profileUploadEndpoint);
      final request = http.MultipartRequest('POST', uri);
      request.headers['Cookie'] = cookie;

      for (final file in files) {
        request.files.add(
          http.MultipartFile.fromBytes(
            file.fieldName,
            file.bytes,
            filename: file.fileName,
          ),
        );
      }

      onProgress?.call(0.3); // Files attached

      final streamedResponse = await request.send();
      onProgress?.call(0.9); // Sent

      final response = await http.Response.fromStream(streamedResponse);
      onProgress?.call(1.0); // Complete

      print('[DocumentUpload] Status: ${response.statusCode}');
      print('[DocumentUpload] Body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final responseData = data['data'] as Map<String, dynamic>;
          return DocumentUploadResult(
            success: true,
            message: responseData['message'] ?? 'Documents uploaded',
            uploadedCount: responseData['uploadedCount'] ?? files.length,
            uploadedFields: List<String>.from(responseData['fields'] ?? []),
          );
        }
      }

      final errorData = json.decode(response.body);
      return DocumentUploadResult(
        success: false,
        message: errorData['message'] ?? 'Upload failed',
      );
    } catch (e) {
      print('[DocumentUpload] Error: $e');
      return DocumentUploadResult(success: false, message: 'Upload failed: $e');
    }
  }

  /// Guess MIME type from file extension
  static String getMimeType(String fileName) {
    final ext = fileName.split('.').last.toLowerCase();
    const mimeTypes = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'pdf': 'application/pdf',
    };
    return mimeTypes[ext] ?? 'application/octet-stream';
  }

  /// Read file bytes from path
  static Future<Uint8List?> readFileBytes(String filePath) async {
    try {
      return await File(filePath).readAsBytes();
    } catch (e) {
      print('[DocumentUpload] Error reading file: $e');
      return null;
    }
  }
}
