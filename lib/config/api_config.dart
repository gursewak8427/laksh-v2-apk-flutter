class ApiConfig {
  static const String baseUrl = 'http://10.104.212.240:3000';

  // Jobs
  static String get jobsEndpoint => '$baseUrl/api/jobs';
  static String jobByIdEndpoint(String id) => '$baseUrl/api/jobs/$id';

  // Auth
  static String get sendOtpEndpoint => '$baseUrl/api/auth/send-otp';
  static String get verifyOtpEndpoint => '$baseUrl/api/auth/verify-otp';
  static String get checkAuthEndpoint => '$baseUrl/api/auth/me';
  static String get logoutEndpoint => '$baseUrl/api/auth/logout';

  // Legacy profile (old User.profile — kept for autofill)
  static String get profileEndpoint => '$baseUrl/api/profile';

  // New full profile (separate Profile collection)
  static String get profileDataEndpoint => '$baseUrl/api/profile/data';
  static String get profileStatusEndpoint => '$baseUrl/api/profile/status';
  static String get profileUploadEndpoint => '$baseUrl/api/profile/upload';

  // AI autofill
  static String get autofillSuggestEndpoint => '$baseUrl/api/ai/autofill-suggest';
  static String get autofillBulkEndpoint => '$baseUrl/api/ai/autofill-bulk';
}
