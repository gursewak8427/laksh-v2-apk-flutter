import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/user_profile.dart';
import 'auth_manager.dart';

class AIAutofillService {
  /// Get AI-powered suggestions for a form field based on user profile
  /// This matches field labels, transforms data, and matches select option values
  static Future<List<String>> getAISuggestions({
    required UserProfile profile,
    String? fieldName,
    String? fieldId,
    String? placeholder,
    String? fieldType,
    List<String>? selectOptions, // Available options for select/dropdown fields
  }) async {
    try {
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/ai/autofill-suggest');
      
      final requestBody = {
        'profile': profile.toJson(),
        'fieldInfo': {
          'name': fieldName ?? '',
          'id': fieldId ?? '',
          'placeholder': placeholder ?? '',
          'type': fieldType ?? 'text',
        },
        if (selectOptions != null && selectOptions.isNotEmpty)
          'selectOptions': selectOptions,
      };

      final cookie = AuthManager.getAuthCookie();
      final response = await http.post(
        uri,
        headers: {
          'Content-Type': 'application/json',
          if (cookie != null) 'Cookie': cookie,
        },
        body: json.encode(requestBody),
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final suggestions = data['data']['suggestions'] as List<dynamic>?;
          if (suggestions != null) {
            return suggestions.map((s) => s.toString()).toList();
          }
        }
      }

      // Fallback to basic matching if AI fails
      return _getBasicSuggestions(
        profile: profile,
        fieldName: fieldName,
        fieldId: fieldId,
        placeholder: placeholder,
        fieldType: fieldType,
        selectOptions: selectOptions,
      );
    } catch (e) {
      print('Error getting AI suggestions: $e');
      // Fallback to basic matching
      return _getBasicSuggestions(
        profile: profile,
        fieldName: fieldName,
        fieldId: fieldId,
        placeholder: placeholder,
        fieldType: fieldType,
        selectOptions: selectOptions,
      );
    }
  }

  /// Basic fallback matching without AI
  static List<String> _getBasicSuggestions({
    required UserProfile profile,
    String? fieldName,
    String? fieldId,
    String? placeholder,
    String? fieldType,
    List<String>? selectOptions,
  }) {
    final normalizedName = _normalizeFieldName(fieldName ?? fieldId ?? placeholder ?? '');

    // Check for select options matching (for gender, etc.)
    if (selectOptions != null && selectOptions.isNotEmpty) {
      final matched = _matchSelectOption(
        profile: profile,
        fieldName: normalizedName,
        selectOptions: selectOptions,
      );
      if (matched != null) {
        return [matched];
      }
    }

    // Match by field name/ID/placeholder
    final personal = profile.personalInfo;
    final contact = profile.contactInfo;
    final education = profile.educationInfo;
    final address = profile.addressInfo;

    // Name fields
    if (_matchesField(normalizedName, ['name', 'fullname', 'full_name'])) {
      if (personal.fullName != null && personal.fullName!.isNotEmpty) {
        return [personal.fullName!];
      }
      if (personal.firstName != null && personal.lastName != null) {
        return ['${personal.firstName} ${personal.lastName}'];
      }
      if (personal.firstName != null) {
        return [personal.firstName!];
      }
    }

    if (_matchesField(normalizedName, ['firstname', 'first_name', 'fname'])) {
      if (personal.firstName != null) {
        return [personal.firstName!];
      }
    }

    if (_matchesField(normalizedName, ['lastname', 'last_name', 'lname'])) {
      if (personal.lastName != null) {
        return [personal.lastName!];
      }
    }

    // Email
    if (_matchesField(normalizedName, ['email', 'mail']) ||
        fieldType == 'email') {
      if (contact.email != null) {
        return [contact.email!];
      }
    }

    // Phone
    if (_matchesField(normalizedName, ['phone', 'mobile', 'tel', 'contact']) ||
        fieldType == 'tel') {
      if (contact.phone != null) {
        return [contact.phone!];
      }
      if (contact.alternatePhone != null) {
        return [contact.alternatePhone!];
      }
    }

    // Date of Birth
    if (_matchesField(normalizedName, ['dob', 'dateofbirth', 'birthdate'])) {
      if (personal.dateOfBirth != null) {
        return [personal.dateOfBirth!];
      }
    }

    // Gender
    if (_matchesField(normalizedName, ['gender', 'sex'])) {
      if (personal.gender != null) {
        return [personal.gender!];
      }
    }

    // Address fields
    if (_matchesField(normalizedName, ['address', 'addr'])) {
      final addrParts = <String>[];
      if (address.addressLine1 != null) {
        addrParts.add(address.addressLine1!);
      }
      if (address.addressLine2 != null) {
        addrParts.add(address.addressLine2!);
      }
      if (addrParts.isNotEmpty) {
        return [addrParts.join(', ')];
      }
    }

    if (_matchesField(normalizedName, ['city'])) {
      if (address.city != null) {
        return [address.city!];
      }
    }

    if (_matchesField(normalizedName, ['state'])) {
      if (address.state != null) {
        return [address.state!];
      }
    }

    if (_matchesField(normalizedName, ['pincode', 'pin', 'zip', 'postal'])) {
      if (address.pincode != null) {
        return [address.pincode!];
      }
    }

    // Education fields
    if (_matchesField(normalizedName, ['qualification', 'degree'])) {
      if (education.degree != null) {
        return [education.degree!];
      }
      if (education.qualification != null) {
        return [education.qualification!];
      }
    }

    if (_matchesField(normalizedName, ['college', 'institution'])) {
      if (education.college != null) {
        return [education.college!];
      }
    }

    if (_matchesField(normalizedName, ['university'])) {
      if (education.university != null) {
        return [education.university!];
      }
    }

    if (_matchesField(normalizedName, ['percentage', 'percent'])) {
      if (education.percentage != null) {
        return [education.percentage!];
      }
    }

    if (_matchesField(normalizedName, ['cgpa', 'gpa'])) {
      if (education.cgpa != null) {
        return [education.cgpa!];
      }
    }

    // Documents
    if (_matchesField(normalizedName, ['aadhar', 'aadhaar'])) {
      if (personal.aadharNumber != null) {
        return [personal.aadharNumber!];
      }
    }

    if (_matchesField(normalizedName, ['pan'])) {
      if (personal.panNumber != null) {
        return [personal.panNumber!];
      }
    }

    return [];
  }

  /// Match select option values (e.g., "MALE" in DB → "male" in form)
  static String? _matchSelectOption({
    required UserProfile profile,
    required String fieldName,
    required List<String> selectOptions,
  }) {
    if (_matchesField(fieldName, ['gender', 'sex'])) {
      final dbGender = profile.personalInfo.gender?.toUpperCase();
      if (dbGender == null) return null;

      // Try exact match first
      for (final option in selectOptions) {
        if (option.toUpperCase() == dbGender) {
          return option; // Return the exact form option
        }
      }

      // Try partial match
      for (final option in selectOptions) {
        final optionUpper = option.toUpperCase();
        if (optionUpper.contains(dbGender) || dbGender.contains(optionUpper)) {
          return option;
        }
      }

      // Try common variations
      if (dbGender.contains('MALE') || dbGender == 'M') {
        for (final option in selectOptions) {
          if (option.toUpperCase().contains('MALE') ||
              option.toUpperCase() == 'M') {
            return option;
          }
        }
      }

      if (dbGender.contains('FEMALE') || dbGender == 'F') {
        for (final option in selectOptions) {
          if (option.toUpperCase().contains('FEMALE') ||
              option.toUpperCase() == 'F') {
            return option;
          }
        }
      }
    }

    return null;
  }

  static bool _matchesField(String normalized, List<String> patterns) {
    for (final pattern in patterns) {
      if (normalized.contains(pattern) || pattern.contains(normalized)) {
        return true;
      }
    }
    return false;
  }

  static String _normalizeFieldName(String name) {
    return name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }
}
