class UserProfile {
  final String? id;
  final PersonalInfo personalInfo;
  final ContactInfo contactInfo;
  final EducationInfo educationInfo;
  final AddressInfo addressInfo;
  final List<DocumentInfo> documents;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserProfile({
    this.id,
    required this.personalInfo,
    required this.contactInfo,
    required this.educationInfo,
    required this.addressInfo,
    this.documents = const [],
    this.createdAt,
    this.updatedAt,
  });

  factory UserProfile.empty() {
    return UserProfile(
      personalInfo: PersonalInfo.empty(),
      contactInfo: ContactInfo.empty(),
      educationInfo: EducationInfo.empty(),
      addressInfo: AddressInfo.empty(),
      documents: [],
    );
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['_id'] ?? json['id'],
      personalInfo: PersonalInfo.fromJson(json['personalInfo'] ?? {}),
      contactInfo: ContactInfo.fromJson(json['contactInfo'] ?? {}),
      educationInfo: EducationInfo.fromJson(json['educationInfo'] ?? {}),
      addressInfo: AddressInfo.fromJson(json['addressInfo'] ?? {}),
      documents: (json['documents'] as List<dynamic>?)
              ?.map((d) => DocumentInfo.fromJson(d))
              .toList() ??
          [],
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'])
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (id != null) '_id': id,
      'personalInfo': personalInfo.toJson(),
      'contactInfo': contactInfo.toJson(),
      'educationInfo': educationInfo.toJson(),
      'addressInfo': addressInfo.toJson(),
      'documents': documents.map((d) => d.toJson()).toList(),
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
      if (updatedAt != null) 'updatedAt': updatedAt!.toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? id,
    PersonalInfo? personalInfo,
    ContactInfo? contactInfo,
    EducationInfo? educationInfo,
    AddressInfo? addressInfo,
    List<DocumentInfo>? documents,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      personalInfo: personalInfo ?? this.personalInfo,
      contactInfo: contactInfo ?? this.contactInfo,
      educationInfo: educationInfo ?? this.educationInfo,
      addressInfo: addressInfo ?? this.addressInfo,
      documents: documents ?? this.documents,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

class PersonalInfo {
  final String? firstName;
  final String? lastName;
  final String? fullName;
  final String? dateOfBirth;
  final String? gender;
  final String? fatherName;
  final String? motherName;
  final String? aadharNumber;
  final String? panNumber;

  PersonalInfo({
    this.firstName,
    this.lastName,
    this.fullName,
    this.dateOfBirth,
    this.gender,
    this.fatherName,
    this.motherName,
    this.aadharNumber,
    this.panNumber,
  });

  factory PersonalInfo.empty() {
    return PersonalInfo();
  }

  factory PersonalInfo.fromJson(Map<String, dynamic> json) {
    return PersonalInfo(
      firstName: json['firstName'],
      lastName: json['lastName'],
      fullName: json['fullName'],
      dateOfBirth: json['dateOfBirth'],
      gender: json['gender'],
      fatherName: json['fatherName'],
      motherName: json['motherName'],
      aadharNumber: json['aadharNumber'],
      panNumber: json['panNumber'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (firstName != null) 'firstName': firstName,
      if (lastName != null) 'lastName': lastName,
      if (fullName != null) 'fullName': fullName,
      if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
      if (gender != null) 'gender': gender,
      if (fatherName != null) 'fatherName': fatherName,
      if (motherName != null) 'motherName': motherName,
      if (aadharNumber != null) 'aadharNumber': aadharNumber,
      if (panNumber != null) 'panNumber': panNumber,
    };
  }

  PersonalInfo copyWith({
    String? firstName,
    String? lastName,
    String? fullName,
    String? dateOfBirth,
    String? gender,
    String? fatherName,
    String? motherName,
    String? aadharNumber,
    String? panNumber,
  }) {
    return PersonalInfo(
      firstName: firstName ?? this.firstName,
      lastName: lastName ?? this.lastName,
      fullName: fullName ?? this.fullName,
      dateOfBirth: dateOfBirth ?? this.dateOfBirth,
      gender: gender ?? this.gender,
      fatherName: fatherName ?? this.fatherName,
      motherName: motherName ?? this.motherName,
      aadharNumber: aadharNumber ?? this.aadharNumber,
      panNumber: panNumber ?? this.panNumber,
    );
  }
}

class ContactInfo {
  final String? email;
  final String? phone;
  final String? alternatePhone;

  ContactInfo({
    this.email,
    this.phone,
    this.alternatePhone,
  });

  factory ContactInfo.empty() {
    return ContactInfo();
  }

  factory ContactInfo.fromJson(Map<String, dynamic> json) {
    return ContactInfo(
      email: json['email'],
      phone: json['phone'],
      alternatePhone: json['alternatePhone'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (email != null) 'email': email,
      if (phone != null) 'phone': phone,
      if (alternatePhone != null) 'alternatePhone': alternatePhone,
    };
  }

  ContactInfo copyWith({
    String? email,
    String? phone,
    String? alternatePhone,
  }) {
    return ContactInfo(
      email: email ?? this.email,
      phone: phone ?? this.phone,
      alternatePhone: alternatePhone ?? this.alternatePhone,
    );
  }
}

class EducationInfo {
  final String? qualification;
  final String? degree;
  final String? college;
  final String? university;
  final String? percentage;
  final String? cgpa;
  final String? passingYear;
  final String? specialization;

  EducationInfo({
    this.qualification,
    this.degree,
    this.college,
    this.university,
    this.percentage,
    this.cgpa,
    this.passingYear,
    this.specialization,
  });

  factory EducationInfo.empty() {
    return EducationInfo();
  }

  factory EducationInfo.fromJson(Map<String, dynamic> json) {
    return EducationInfo(
      qualification: json['qualification'],
      degree: json['degree'],
      college: json['college'],
      university: json['university'],
      percentage: json['percentage'],
      cgpa: json['cgpa'],
      passingYear: json['passingYear'],
      specialization: json['specialization'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (qualification != null) 'qualification': qualification,
      if (degree != null) 'degree': degree,
      if (college != null) 'college': college,
      if (university != null) 'university': university,
      if (percentage != null) 'percentage': percentage,
      if (cgpa != null) 'cgpa': cgpa,
      if (passingYear != null) 'passingYear': passingYear,
      if (specialization != null) 'specialization': specialization,
    };
  }

  EducationInfo copyWith({
    String? qualification,
    String? degree,
    String? college,
    String? university,
    String? percentage,
    String? cgpa,
    String? passingYear,
    String? specialization,
  }) {
    return EducationInfo(
      qualification: qualification ?? this.qualification,
      degree: degree ?? this.degree,
      college: college ?? this.college,
      university: university ?? this.university,
      percentage: percentage ?? this.percentage,
      cgpa: cgpa ?? this.cgpa,
      passingYear: passingYear ?? this.passingYear,
      specialization: specialization ?? this.specialization,
    );
  }
}

class AddressInfo {
  final String? addressLine1;
  final String? addressLine2;
  final String? city;
  final String? state;
  final String? pincode;
  final String? country;

  AddressInfo({
    this.addressLine1,
    this.addressLine2,
    this.city,
    this.state,
    this.pincode,
    this.country,
  });

  factory AddressInfo.empty() {
    return AddressInfo();
  }

  factory AddressInfo.fromJson(Map<String, dynamic> json) {
    return AddressInfo(
      addressLine1: json['addressLine1'],
      addressLine2: json['addressLine2'],
      city: json['city'],
      state: json['state'],
      pincode: json['pincode'],
      country: json['country'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (addressLine1 != null) 'addressLine1': addressLine1,
      if (addressLine2 != null) 'addressLine2': addressLine2,
      if (city != null) 'city': city,
      if (state != null) 'state': state,
      if (pincode != null) 'pincode': pincode,
      if (country != null) 'country': country,
    };
  }

  AddressInfo copyWith({
    String? addressLine1,
    String? addressLine2,
    String? city,
    String? state,
    String? pincode,
    String? country,
  }) {
    return AddressInfo(
      addressLine1: addressLine1 ?? this.addressLine1,
      addressLine2: addressLine2 ?? this.addressLine2,
      city: city ?? this.city,
      state: state ?? this.state,
      pincode: pincode ?? this.pincode,
      country: country ?? this.country,
    );
  }
}

class DocumentInfo {
  final String? type;
  final String? number;
  final String? issueDate;
  final String? expiryDate;

  DocumentInfo({
    this.type,
    this.number,
    this.issueDate,
    this.expiryDate,
  });

  factory DocumentInfo.fromJson(Map<String, dynamic> json) {
    return DocumentInfo(
      type: json['type'],
      number: json['number'],
      issueDate: json['issueDate'],
      expiryDate: json['expiryDate'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      if (type != null) 'type': type,
      if (number != null) 'number': number,
      if (issueDate != null) 'issueDate': issueDate,
      if (expiryDate != null) 'expiryDate': expiryDate,
    };
  }
}
