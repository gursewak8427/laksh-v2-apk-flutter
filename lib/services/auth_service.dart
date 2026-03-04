import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import 'auth_manager.dart';

class AuthService {
  /// Get current cookies (for use by other services)
  static String? getCookies() => AuthManager.getAuthCookie();

  static Future<void> _saveCookies(String? setCookieHeader) async {
    if (setCookieHeader == null || setCookieHeader.isEmpty) return;
    
    try {
      // Extract cookie value from Set-Cookie header
      // Format: "laksh_token=xxx; Path=/; HttpOnly; SameSite=Lax"
      final cookieMatch = RegExp(r'([^=]+)=([^;]+)').firstMatch(setCookieHeader);
      if (cookieMatch != null) {
        final cookieName = cookieMatch.group(1)!.trim();
        final cookieValue = cookieMatch.group(2)!.trim();
        final cookie = '$cookieName=$cookieValue';
        
        print('Saving cookie: $cookie');
        await AuthManager.saveAuthCookie(cookie);
      }
    } catch (e) {
      print('Error saving cookies: $e');
    }
  }

  Future<bool> sendOtp(String phone) async {
    try {
      final cleanedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      if (cleanedPhone.length != 10) {
        print('Invalid phone length: ${cleanedPhone.length}');
        return false;
      }

      final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/send-otp');
      print('Sending OTP request to: $uri');
      print('Phone: $cleanedPhone');
      
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode({'phone': cleanedPhone}),
      );

      print('Send OTP Response Status: ${response.statusCode}');
      print('Send OTP Response Body: ${response.body}');

      // Extract and save cookies from response (check both cases)
      String? setCookie = response.headers['set-cookie'] ?? response.headers['Set-Cookie'];
      if (setCookie != null) {
        print('Setting cookie from send-otp: $setCookie');
        await _saveCookies(setCookie);
      }

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error sending OTP: $e');
      print('Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  Future<bool> verifyOtp(String phone, String otp) async {
    try {
      final cleanedPhone = phone.replaceAll(RegExp(r'[^0-9]'), '');
      final cleanedOtp = otp.trim();
      
      if (cleanedPhone.length != 10 || cleanedOtp.length != 6) {
        print('Invalid phone or OTP length - phone: ${cleanedPhone.length}, otp: ${cleanedOtp.length}');
        return false;
      }

      // Don't require cookies for OTP verification - this is the first authenticated request
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/verify-otp');
      final requestBody = {'phone': cleanedPhone, 'otp': cleanedOtp};
      
      print('Verifying OTP - URL: $uri');
      print('Request body: $requestBody');
      
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
        },
        body: json.encode(requestBody),
      );

      print('Verify OTP Response Status: ${response.statusCode}');
      print('Verify OTP Response Body: ${response.body}');
      print('Response Headers: ${response.headers}');

      // Check response first before trying to save anything
      bool verificationSuccess = false;
      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        print('Response data: $data');
        verificationSuccess = data['success'] == true;
      }

      // Only try to save cookies and phone if verification succeeded
      // Use separate try-catch blocks so SharedPreferences errors don't affect the result
      if (verificationSuccess) {
        // Extract and save cookies from response (check both cases)
        String? setCookie = response.headers['set-cookie'] ?? response.headers['Set-Cookie'];
        if (setCookie != null) {
          try {
            print('Setting cookie: $setCookie');
            await _saveCookies(setCookie);
          } catch (cookieError) {
            print('Warning: Failed to save cookies: $cookieError');
            // Continue anyway - cookie is in memory
          }
        }

          // Store phone for reference
          await AuthManager.savePhone(cleanedPhone);
        
        return true;
      } else {
        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          print('OTP verification failed: ${data['error'] ?? 'Unknown error'}');
        } else {
          print('Non-200 status code: ${response.statusCode}');
          try {
            final errorData = json.decode(response.body);
            print('Error response: $errorData');
          } catch (e) {
            print('Could not parse error response');
          }
        }
        return false;
      }
    } catch (e) {
      print('Error verifying OTP: $e');
      print('Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  Future<bool> checkAuth() async {
    // First check if we have a cookie stored
    final cookie = AuthManager.getAuthCookie();
    if (cookie == null || cookie.isEmpty) {
      return false;
    }

    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/me');
      final response = await http.get(
        uri,
        headers: {
          'Cookie': cookie,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        final isAuth = data['success'] == true;
        
        // Update auth status if verification failed
        if (!isAuth) {
          await AuthManager.logout();
        }
        
        return isAuth;
      }
      
      // If API call failed, clear auth
      await AuthManager.logout();
      return false;
    } catch (e) {
      print('Error checking auth: $e');
      return false;
    }
  }

  Future<String?> getStoredPhone() async {
    return await AuthManager.getPhone();
  }

  Future<void> logout() async {
    try {
      final cookie = AuthManager.getAuthCookie();
      if (cookie != null) {
        final uri = Uri.parse('${ApiConfig.baseUrl}/api/auth/logout');
        await http.post(
          uri,
          headers: {
            'Cookie': cookie,
          },
        );
      }
    } catch (e) {
      print('Error calling logout API: $e');
    } finally {
      await AuthManager.logout();
    }
  }
}
