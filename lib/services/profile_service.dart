import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/api_config.dart';
import '../models/user_profile.dart';
import 'auth_manager.dart';

class ProfileService {
  String? _getCookies() {
    return AuthManager.getAuthCookie();
  }

  Future<UserProfile?> getProfile() async {
    try {
      final cookies = _getCookies();
      if (cookies == null) {
        print('No auth cookie available for profile fetch');
        return null;
      }
      
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/profile');
      final response = await http.get(
        uri,
        headers: {
          'Cookie': cookies,
        },
      );

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true && data['data'] != null) {
          final backendData = data['data'];
          // Map backend structure to Flutter structure
          return _mapBackendToFlutter(backendData);
        }
      }
      return null;
    } catch (e) {
      print('Error fetching profile: $e');
      return null;
    }
  }

  Future<bool> saveProfile(UserProfile profile) async {
    try {
      final cookies = _getCookies();
      if (cookies == null) {
        print('No auth cookie available for profile save');
        return false;
      }
      
      final uri = Uri.parse('${ApiConfig.baseUrl}/api/profile');
      // Map Flutter structure to backend structure
      final backendData = _mapFlutterToBackend(profile);
      
      print('Saving profile data: ${json.encode(backendData)}');
      print('Father name: ${profile.personalInfo.fatherName}');
      print('Mother name: ${profile.personalInfo.motherName}');
      
      final response = await http.put(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Cookie': cookies,
        },
        body: json.encode(backendData),
      );

      print('Profile save response status: ${response.statusCode}');
      print('Profile save response body: ${response.body}');

      if (response.statusCode == 200 || response.statusCode == 201) {
        final data = json.decode(response.body);
        return data['success'] == true;
      }
      return false;
    } catch (e) {
      print('Error saving profile: $e');
      return false;
    }
  }

  /// Map backend profile structure to Flutter structure
  UserProfile _mapBackendToFlutter(Map<String, dynamic> backend) {
    final basic = backend['basic'] as Map<String, dynamic>? ?? {};
    final contact = backend['contact'] as Map<String, dynamic>? ?? {};
    final education = backend['education'] as List<dynamic>? ?? [];
    final documents = backend['documents'] as List<dynamic>? ?? [];

    // Extract name parts
    final fullName = basic['name'] as String?;
    final nameParts = fullName?.split(' ') ?? [];
    final firstName = nameParts.isNotEmpty ? nameParts[0] : null;
    final lastName = nameParts.length > 1 ? nameParts.sublist(1).join(' ') : null;

    return UserProfile(
      personalInfo: PersonalInfo(
        firstName: firstName,
        lastName: lastName,
        fullName: fullName,
        dateOfBirth: basic['dob'],
        gender: basic['gender'],
        fatherName: basic['fatherName'],
        motherName: basic['motherName'],
        aadharNumber: documents.isNotEmpty ? documents[0]['number'] : null,
        panNumber: documents.length > 1 ? documents[1]['number'] : null,
      ),
      contactInfo: ContactInfo(
        email: contact['email'],
        phone: contact['mobile'],
      ),
      educationInfo: education.isNotEmpty
          ? EducationInfo(
              degree: education[0]['level'],
              college: education[0]['school'],
              percentage: education[0]['percentage'],
              passingYear: education[0]['year'],
            )
          : EducationInfo.empty(),
      addressInfo: AddressInfo(
        addressLine1: contact['address'],
        city: contact['city'],
        state: contact['state'],
        pincode: contact['pincode'],
      ),
      documents: documents.map((d) => DocumentInfo(
        type: d['type'],
        number: d['number'],
        issueDate: d['issueDate'],
        expiryDate: d['expiryDate'],
      )).toList(),
    );
  }

  /// Map Flutter profile structure to backend structure
  Map<String, dynamic> _mapFlutterToBackend(UserProfile profile) {
    final fullName = profile.personalInfo.fullName ??
        (profile.personalInfo.firstName != null &&
                profile.personalInfo.lastName != null
            ? '${profile.personalInfo.firstName} ${profile.personalInfo.lastName}'
            : profile.personalInfo.firstName);

    return {
      'basic': {
        if (fullName != null) 'name': fullName,
        if (profile.personalInfo.dateOfBirth != null)
          'dob': profile.personalInfo.dateOfBirth,
        if (profile.personalInfo.gender != null)
          'gender': profile.personalInfo.gender,
        if (profile.personalInfo.fatherName != null)
          'fatherName': profile.personalInfo.fatherName,
        if (profile.personalInfo.motherName != null)
          'motherName': profile.personalInfo.motherName,
      },
      'contact': {
        if (profile.contactInfo.email != null)
          'email': profile.contactInfo.email,
        if (profile.contactInfo.phone != null)
          'mobile': profile.contactInfo.phone,
        if (profile.addressInfo.addressLine1 != null)
          'address': profile.addressInfo.addressLine1,
        if (profile.addressInfo.city != null) 'city': profile.addressInfo.city,
        if (profile.addressInfo.state != null)
          'state': profile.addressInfo.state,
        if (profile.addressInfo.pincode != null)
          'pincode': profile.addressInfo.pincode,
      },
      'education': profile.educationInfo.degree != null
          ? [
              {
                'level': profile.educationInfo.degree,
                'school': profile.educationInfo.college,
                'percentage': profile.educationInfo.percentage,
                'year': profile.educationInfo.passingYear,
              }
            ]
          : [],
      'documents': [
        if (profile.personalInfo.aadharNumber != null)
          {
            'type': 'aadhar',
            'number': profile.personalInfo.aadharNumber,
          },
        if (profile.personalInfo.panNumber != null)
          {
            'type': 'pan',
            'number': profile.personalInfo.panNumber,
          },
      ],
    };
  }
}
