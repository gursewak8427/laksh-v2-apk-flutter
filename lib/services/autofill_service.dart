import '../models/user_profile.dart';
import '../services/profile_service.dart';
import '../services/ai_autofill_service.dart';

class AutofillService {
  static final ProfileService _profileService = ProfileService();
  static UserProfile? _cachedProfile;

  // Mock data for autofill suggestions (fallback)
  // In production, this would fetch from user profile or stored data
  static final Map<String, List<String>> _mockSuggestions = {
    'name': [
      'John Doe',
      'Jane Smith',
      'Raj Kumar',
      'Priya Sharma',
      'Amit Patel',
    ],
    'firstname': [
      'John',
      'Jane',
      'Raj',
      'Priya',
      'Amit',
    ],
    'lastname': [
      'Doe',
      'Smith',
      'Kumar',
      'Sharma',
      'Patel',
    ],
    'email': [
      'john.doe@example.com',
      'jane.smith@example.com',
      'raj.kumar@example.com',
      'priya.sharma@example.com',
      'amit.patel@example.com',
    ],
    'phone': [
      '9876543210',
      '9876543211',
      '9876543212',
      '9876543213',
      '9876543214',
    ],
    'mobile': [
      '9876543210',
      '9876543211',
      '9876543212',
      '9876543213',
      '9876543214',
    ],
    'address': [
      '123 Main Street, City, State 12345',
      '456 Park Avenue, City, State 12346',
      '789 Oak Road, City, State 12347',
    ],
    'city': [
      'Mumbai',
      'Delhi',
      'Bangalore',
      'Hyderabad',
      'Chennai',
    ],
    'state': [
      'Maharashtra',
      'Delhi',
      'Karnataka',
      'Telangana',
      'Tamil Nadu',
    ],
    'pincode': [
      '400001',
      '110001',
      '560001',
      '500001',
      '600001',
    ],
    'dateofbirth': [
      '01/01/1995',
      '15/05/1990',
      '20/10/1992',
      '12/03/1993',
      '25/12/1991',
    ],
    'dob': [
      '01/01/1995',
      '15/05/1990',
      '20/10/1992',
      '12/03/1993',
      '25/12/1991',
    ],
    'fathername': [
      'Father Name 1',
      'Father Name 2',
      'Father Name 3',
    ],
    'mothername': [
      'Mother Name 1',
      'Mother Name 2',
      'Mother Name 3',
    ],
    'qualification': [
      'Bachelor\'s Degree',
      'Master\'s Degree',
      'Diploma',
      'High School',
    ],
    'education': [
      'B.Tech',
      'M.Tech',
      'B.Sc',
      'M.Sc',
      'B.Com',
      'M.Com',
    ],
    'college': [
      'University of Mumbai',
      'Delhi University',
      'Bangalore University',
      'IIT Mumbai',
      'IIT Delhi',
    ],
    'percentage': [
      '85%',
      '90%',
      '75%',
      '80%',
      '95%',
    ],
    'cgpa': [
      '8.5',
      '9.0',
      '7.5',
      '8.0',
      '9.5',
    ],
    'aadhar': [
      '1234 5678 9012',
      '2345 6789 0123',
      '3456 7890 1234',
    ],
    'pan': [
      'ABCDE1234F',
      'FGHIJ5678K',
      'LMNOP9012Q',
    ],
  };

  /// Get suggestions for a field based on its name, id, placeholder, or type
  /// Uses AI-powered matching with user profile data
  static Future<List<String>> getSuggestions({
    String? fieldName,
    String? fieldId,
    String? placeholder,
    String? fieldType,
    List<String>? selectOptions,
  }) async {
    // Load user profile (with caching)
    if (_cachedProfile == null) {
      _cachedProfile = await _profileService.getProfile();
    }

    final profile = _cachedProfile ?? UserProfile.empty();

    // If profile has data, use AI-powered suggestions
    if (_hasProfileData(profile)) {
      return await AIAutofillService.getAISuggestions(
        profile: profile,
        fieldName: fieldName,
        fieldId: fieldId,
        placeholder: placeholder,
        fieldType: fieldType,
        selectOptions: selectOptions,
      );
    }

    // Fallback to mock suggestions if no profile data
    return _getMockSuggestions(
      fieldName: fieldName,
      fieldId: fieldId,
      placeholder: placeholder,
      fieldType: fieldType,
    );
  }

  /// Check if profile has any data
  static bool _hasProfileData(UserProfile profile) {
    return profile.personalInfo.firstName != null ||
        profile.personalInfo.lastName != null ||
        profile.contactInfo.email != null ||
        profile.contactInfo.phone != null ||
        profile.addressInfo.city != null ||
        profile.educationInfo.degree != null;
  }

  /// Get mock suggestions (fallback)
  static List<String> _getMockSuggestions({
    String? fieldName,
    String? fieldId,
    String? placeholder,
    String? fieldType,
  }) {
    // Normalize field identifiers
    final normalizedName = _normalizeFieldName(fieldName ?? '');
    final normalizedId = _normalizeFieldName(fieldId ?? '');
    final normalizedPlaceholder = _normalizeFieldName(placeholder ?? '');

    // Try to find matching suggestions
    String? key;
    
    // Prefer placeholder (closest to what the user actually sees on screen)
    if (normalizedPlaceholder.isNotEmpty && _mockSuggestions.containsKey(normalizedPlaceholder)) {
      key = normalizedPlaceholder;
    }
    // Then check by field name
    else if (normalizedName.isNotEmpty && _mockSuggestions.containsKey(normalizedName)) {
      key = normalizedName;
    }
    // Then check by field id
    else if (normalizedId.isNotEmpty && _mockSuggestions.containsKey(normalizedId)) {
      key = normalizedId;
    }
    // Check by type (for email, tel, etc.)
    else if (fieldType != null) {
      if (fieldType == 'email' && _mockSuggestions.containsKey('email')) {
        key = 'email';
      } else if (fieldType == 'tel' && _mockSuggestions.containsKey('phone')) {
        key = 'phone';
      }
    }

    // Return suggestions or empty list
    if (key != null && _mockSuggestions.containsKey(key)) {
      return _mockSuggestions[key]!;
    }

    // Default suggestions if no match found
    return [
      'Sample Value 1',
      'Sample Value 2',
      'Sample Value 3',
    ];
  }

  /// Clear cached profile (call after profile update)
  static void clearCache() {
    _cachedProfile = null;
  }

  /// Normalize field name to match suggestion keys
  static String _normalizeFieldName(String name) {
    return name
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '')
        .replaceAll(RegExp(r'\s+'), '');
  }
}
