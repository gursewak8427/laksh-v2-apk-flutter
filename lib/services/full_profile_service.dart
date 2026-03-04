import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/full_profile.dart';
import 'auth_manager.dart';

class FullProfileService {
  static String? _getCookie() => AuthManager.getAuthCookie();

  /// Get processing status from backend
  static Future<Map<String, dynamic>> getStatus() async {
    try {
      final cookie = _getCookie();
      if (cookie == null) return {'processingStatus': 'not_started'};

      final response = await http.get(
        Uri.parse(ApiConfig.profileStatusEndpoint),
        headers: {'Cookie': cookie},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) return data['data'] as Map<String, dynamic>;
      }
    } catch (e) {
      print('[FullProfileService] getStatus error: $e');
    }
    return {'processingStatus': 'not_started'};
  }

  /// Fetch full profile data
  static Future<FullProfile?> getProfile() async {
    try {
      final cookie = _getCookie();
      if (cookie == null) return null;

      final response = await http.get(
        Uri.parse(ApiConfig.profileDataEndpoint),
        headers: {'Cookie': cookie},
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          return FullProfile.fromJson(data['data'] as Map<String, dynamic>);
        }
      }
    } catch (e) {
      print('[FullProfileService] getProfile error: $e');
    }
    return null;
  }

  /// Save full profile — returns (success, profileCompletion)
  static Future<({bool success, int completion})> saveProfile(FullProfile profile) async {
    try {
      final cookie = _getCookie();
      if (cookie == null) return (success: false, completion: 0);

      final response = await http.put(
        Uri.parse(ApiConfig.profileDataEndpoint),
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookie,
        },
        body: json.encode(profile.toJson()),
      );

      print('[FullProfileService] save status: ${response.statusCode}');
      print('[FullProfileService] save body: ${response.body}');

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          final c = data['data']?['profileCompletion'];
          return (success: true, completion: (c is int ? c : (c as num?)?.toInt() ?? 0));
        }
      }
    } catch (e) {
      print('[FullProfileService] saveProfile error: $e');
    }
    return (success: false, completion: 0);
  }
}
