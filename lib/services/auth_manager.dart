import 'package:shared_preferences/shared_preferences.dart';

class AuthManager {
  static const String _cookieKey = 'auth_cookie';
  static const String _phoneKey = 'user_phone';
  static const String _isLoggedInKey = 'is_logged_in';
  
  static String? _cachedCookie;
  static bool? _cachedLoginStatus;

  /// Initialize SharedPreferences and load auth state
  static Future<void> initialize() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _cachedCookie = prefs.getString(_cookieKey);
      _cachedLoginStatus = prefs.getBool(_isLoggedInKey) ?? false;
      
      if (_cachedCookie != null) {
        print('AuthManager: Loaded cookie from storage');
      }
    } catch (e) {
      print('AuthManager: Error initializing: $e');
      _cachedCookie = null;
      _cachedLoginStatus = false;
    }
  }

  /// Save authentication cookie
  static Future<bool> saveAuthCookie(String cookie) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cookieKey, cookie);
      await prefs.setBool(_isLoggedInKey, true);
      _cachedCookie = cookie;
      _cachedLoginStatus = true;
      print('AuthManager: Saved auth cookie');
      return true;
    } catch (e) {
      print('AuthManager: Error saving cookie: $e');
      // Still cache in memory
      _cachedCookie = cookie;
      _cachedLoginStatus = true;
      return false;
    }
  }

  /// Save user phone
  static Future<bool> savePhone(String phone) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_phoneKey, phone);
      return true;
    } catch (e) {
      print('AuthManager: Error saving phone: $e');
      return false;
    }
  }

  /// Get authentication cookie
  static String? getAuthCookie() {
    return _cachedCookie;
  }

  /// Get user phone
  static Future<String?> getPhone() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString(_phoneKey);
    } catch (e) {
      print('AuthManager: Error getting phone: $e');
      return null;
    }
  }

  /// Check if user is logged in
  static bool isLoggedIn() {
    return _cachedLoginStatus == true && _cachedCookie != null && _cachedCookie!.isNotEmpty;
  }

  /// Clear authentication data
  static Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_cookieKey);
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_phoneKey);
      _cachedCookie = null;
      _cachedLoginStatus = false;
      print('AuthManager: Logged out');
    } catch (e) {
      print('AuthManager: Error logging out: $e');
      // Clear cache anyway
      _cachedCookie = null;
      _cachedLoginStatus = false;
    }
  }
}
