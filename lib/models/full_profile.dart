// Full profile model matching the backend Profile collection schema

class FullProfile {
  final String? id;
  final String processingStatus; // not_started | pending | processing | completed | failed
  final String? processingError;
  final BasicInfo basicInfo;
  final ContactInfo contactInfo;
  final AddressInfo address;
  final IdentityDocuments identityDocuments;
  final EducationInfo education;
  final UploadedFiles uploadedFiles;
  final int profileCompletion;

  FullProfile({
    this.id,
    this.processingStatus = 'not_started',
    this.processingError,
    required this.basicInfo,
    required this.contactInfo,
    required this.address,
    required this.identityDocuments,
    required this.education,
    required this.uploadedFiles,
    this.profileCompletion = 0,
  });

  factory FullProfile.empty() => FullProfile(
        processingStatus: 'not_started',
        basicInfo: BasicInfo.empty(),
        contactInfo: ContactInfo.empty(),
        address: AddressInfo.empty(),
        identityDocuments: IdentityDocuments.empty(),
        education: EducationInfo.empty(),
        uploadedFiles: UploadedFiles.empty(),
      );

  factory FullProfile.fromJson(Map<String, dynamic> json) => FullProfile(
        id: json['_id']?.toString() ?? json['id']?.toString(),
        processingStatus: json['processingStatus'] ?? 'not_started',
        processingError: json['processingError'],
        basicInfo: BasicInfo.fromJson(json['basicInfo'] as Map<String, dynamic>? ?? {}),
        contactInfo: ContactInfo.fromJson(json['contactInfo'] as Map<String, dynamic>? ?? {}),
        address: AddressInfo.fromJson(json['address'] as Map<String, dynamic>? ?? {}),
        identityDocuments:
            IdentityDocuments.fromJson(json['identityDocuments'] as Map<String, dynamic>? ?? {}),
        education: EducationInfo.fromJson(json['education'] as Map<String, dynamic>? ?? {}),
        uploadedFiles:
            UploadedFiles.fromJson(json['uploadedFiles'] as Map<String, dynamic>? ?? {}),
        profileCompletion: json['profileCompletion'] ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'basicInfo': basicInfo.toJson(),
        'contactInfo': contactInfo.toJson(),
        'address': address.toJson(),
        'identityDocuments': identityDocuments.toJson(),
        'education': education.toJson(),
        'uploadedFiles': uploadedFiles.toJson(),
      };

  FullProfile copyWith({
    String? id,
    String? processingStatus,
    String? processingError,
    BasicInfo? basicInfo,
    ContactInfo? contactInfo,
    AddressInfo? address,
    IdentityDocuments? identityDocuments,
    EducationInfo? education,
    UploadedFiles? uploadedFiles,
    int? profileCompletion,
  }) =>
      FullProfile(
        id: id ?? this.id,
        processingStatus: processingStatus ?? this.processingStatus,
        processingError: processingError ?? this.processingError,
        basicInfo: basicInfo ?? this.basicInfo,
        contactInfo: contactInfo ?? this.contactInfo,
        address: address ?? this.address,
        identityDocuments: identityDocuments ?? this.identityDocuments,
        education: education ?? this.education,
        uploadedFiles: uploadedFiles ?? this.uploadedFiles,
        profileCompletion: profileCompletion ?? this.profileCompletion,
      );
}

// ─── Basic Info ───────────────────────────────────────────────────────────────

class BasicInfo {
  final String? firstName;
  final String? lastName;
  final String? fatherName;
  final String? motherName;
  final String? dateOfBirth;
  final String? gender;
  final String? maritalStatus;
  final String? nationality;
  final String? category;
  final String? subCategory;
  final String? religion;
  final String? domicileState;
  final List<String> identificationMarks;

  BasicInfo({
    this.firstName,
    this.lastName,
    this.fatherName,
    this.motherName,
    this.dateOfBirth,
    this.gender,
    this.maritalStatus,
    this.nationality,
    this.category,
    this.subCategory,
    this.religion,
    this.domicileState,
    this.identificationMarks = const [],
  });

  factory BasicInfo.empty() => BasicInfo();

  factory BasicInfo.fromJson(Map<String, dynamic> json) => BasicInfo(
        firstName: json['firstName'],
        lastName: json['lastName'],
        fatherName: json['fatherName'],
        motherName: json['motherName'],
        dateOfBirth: json['dateOfBirth'],
        gender: json['gender'],
        maritalStatus: json['maritalStatus'],
        nationality: json['nationality'],
        category: json['category'],
        subCategory: json['subCategory'],
        religion: json['religion'],
        domicileState: json['domicileState'],
        identificationMarks: json['identificationMarks'] != null
            ? List<String>.from(json['identificationMarks'] as List)
            : [],
      );

  Map<String, dynamic> toJson() => {
        if (firstName != null) 'firstName': firstName,
        if (lastName != null) 'lastName': lastName,
        if (fatherName != null) 'fatherName': fatherName,
        if (motherName != null) 'motherName': motherName,
        if (dateOfBirth != null) 'dateOfBirth': dateOfBirth,
        if (gender != null) 'gender': gender,
        if (maritalStatus != null) 'maritalStatus': maritalStatus,
        if (nationality != null) 'nationality': nationality,
        if (category != null) 'category': category,
        if (subCategory != null) 'subCategory': subCategory,
        if (religion != null) 'religion': religion,
        if (domicileState != null) 'domicileState': domicileState,
        if (identificationMarks.isNotEmpty) 'identificationMarks': identificationMarks,
      };

  String? get fullName {
    if (firstName != null && lastName != null) return '$firstName $lastName';
    return firstName ?? lastName;
  }

  BasicInfo copyWith({
    String? firstName,
    String? lastName,
    String? fatherName,
    String? motherName,
    String? dateOfBirth,
    String? gender,
    String? maritalStatus,
    String? nationality,
    String? category,
    String? subCategory,
    String? religion,
    String? domicileState,
    List<String>? identificationMarks,
  }) =>
      BasicInfo(
        firstName: firstName ?? this.firstName,
        lastName: lastName ?? this.lastName,
        fatherName: fatherName ?? this.fatherName,
        motherName: motherName ?? this.motherName,
        dateOfBirth: dateOfBirth ?? this.dateOfBirth,
        gender: gender ?? this.gender,
        maritalStatus: maritalStatus ?? this.maritalStatus,
        nationality: nationality ?? this.nationality,
        category: category ?? this.category,
        subCategory: subCategory ?? this.subCategory,
        religion: religion ?? this.religion,
        domicileState: domicileState ?? this.domicileState,
        identificationMarks: identificationMarks ?? this.identificationMarks,
      );
}

// ─── Contact Info ─────────────────────────────────────────────────────────────

class ContactInfo {
  final String? primaryMobile;
  final String? alternateMobile;
  final String? primaryEmail;
  final String? alternateEmail;

  ContactInfo({
    this.primaryMobile,
    this.alternateMobile,
    this.primaryEmail,
    this.alternateEmail,
  });

  factory ContactInfo.empty() => ContactInfo();

  factory ContactInfo.fromJson(Map<String, dynamic> json) => ContactInfo(
        primaryMobile: json['primaryMobile'],
        alternateMobile: json['alternateMobile'],
        primaryEmail: json['primaryEmail'],
        alternateEmail: json['alternateEmail'],
      );

  Map<String, dynamic> toJson() => {
        if (primaryMobile != null) 'primaryMobile': primaryMobile,
        if (alternateMobile != null) 'alternateMobile': alternateMobile,
        if (primaryEmail != null) 'primaryEmail': primaryEmail,
        if (alternateEmail != null) 'alternateEmail': alternateEmail,
      };

  ContactInfo copyWith({
    String? primaryMobile,
    String? alternateMobile,
    String? primaryEmail,
    String? alternateEmail,
  }) =>
      ContactInfo(
        primaryMobile: primaryMobile ?? this.primaryMobile,
        alternateMobile: alternateMobile ?? this.alternateMobile,
        primaryEmail: primaryEmail ?? this.primaryEmail,
        alternateEmail: alternateEmail ?? this.alternateEmail,
      );
}

// ─── Address ──────────────────────────────────────────────────────────────────

class AddressFields {
  final String? house;
  final String? street;
  final String? villageOrCity;
  final String? district;
  final String? state;
  final String? pinCode;
  final String? policeStation;
  final String? postOffice;

  AddressFields({
    this.house,
    this.street,
    this.villageOrCity,
    this.district,
    this.state,
    this.pinCode,
    this.policeStation,
    this.postOffice,
  });

  factory AddressFields.empty() => AddressFields();

  factory AddressFields.fromJson(Map<String, dynamic> json) => AddressFields(
        house: json['house'],
        street: json['street'],
        villageOrCity: json['villageOrCity'],
        district: json['district'],
        state: json['state'],
        pinCode: json['pinCode'],
        policeStation: json['policeStation'],
        postOffice: json['postOffice'],
      );

  Map<String, dynamic> toJson() => {
        if (house != null) 'house': house,
        if (street != null) 'street': street,
        if (villageOrCity != null) 'villageOrCity': villageOrCity,
        if (district != null) 'district': district,
        if (state != null) 'state': state,
        if (pinCode != null) 'pinCode': pinCode,
        if (policeStation != null) 'policeStation': policeStation,
        if (postOffice != null) 'postOffice': postOffice,
      };

  AddressFields copyWith({
    String? house,
    String? street,
    String? villageOrCity,
    String? district,
    String? state,
    String? pinCode,
    String? policeStation,
    String? postOffice,
  }) =>
      AddressFields(
        house: house ?? this.house,
        street: street ?? this.street,
        villageOrCity: villageOrCity ?? this.villageOrCity,
        district: district ?? this.district,
        state: state ?? this.state,
        pinCode: pinCode ?? this.pinCode,
        policeStation: policeStation ?? this.policeStation,
        postOffice: postOffice ?? this.postOffice,
      );
}

class AddressInfo {
  final AddressFields permanent;
  final bool sameAsPermanent;
  final AddressFields correspondence;

  AddressInfo({
    required this.permanent,
    this.sameAsPermanent = true,
    required this.correspondence,
  });

  factory AddressInfo.empty() => AddressInfo(
        permanent: AddressFields.empty(),
        correspondence: AddressFields.empty(),
      );

  factory AddressInfo.fromJson(Map<String, dynamic> json) => AddressInfo(
        permanent: AddressFields.fromJson(json['permanent'] as Map<String, dynamic>? ?? {}),
        sameAsPermanent: json['correspondence']?['sameAsPermanent'] ?? true,
        correspondence:
            AddressFields.fromJson(json['correspondence'] as Map<String, dynamic>? ?? {}),
      );

  Map<String, dynamic> toJson() => {
        'permanent': permanent.toJson(),
        'correspondence': {
          'sameAsPermanent': sameAsPermanent,
          ...correspondence.toJson(),
        },
      };

  AddressInfo copyWith({
    AddressFields? permanent,
    bool? sameAsPermanent,
    AddressFields? correspondence,
  }) =>
      AddressInfo(
        permanent: permanent ?? this.permanent,
        sameAsPermanent: sameAsPermanent ?? this.sameAsPermanent,
        correspondence: correspondence ?? this.correspondence,
      );
}

// ─── Identity Documents ───────────────────────────────────────────────────────

class IdentityDocuments {
  final String? aadhaarNumber;
  final String? panNumber;
  final String? voterIdNumber;
  final String? passportNumber;

  IdentityDocuments({
    this.aadhaarNumber,
    this.panNumber,
    this.voterIdNumber,
    this.passportNumber,
  });

  factory IdentityDocuments.empty() => IdentityDocuments();

  factory IdentityDocuments.fromJson(Map<String, dynamic> json) => IdentityDocuments(
        aadhaarNumber: json['aadhaar']?['number'],
        panNumber: json['pan']?['number'],
        voterIdNumber: json['voterId']?['number'],
        passportNumber: json['passport']?['number'],
      );

  Map<String, dynamic> toJson() => {
        'aadhaar': {if (aadhaarNumber != null) 'number': aadhaarNumber},
        'pan': {if (panNumber != null) 'number': panNumber},
        'voterId': {if (voterIdNumber != null) 'number': voterIdNumber},
        'passport': {if (passportNumber != null) 'number': passportNumber},
      };

  IdentityDocuments copyWith({
    String? aadhaarNumber,
    String? panNumber,
    String? voterIdNumber,
    String? passportNumber,
  }) =>
      IdentityDocuments(
        aadhaarNumber: aadhaarNumber ?? this.aadhaarNumber,
        panNumber: panNumber ?? this.panNumber,
        voterIdNumber: voterIdNumber ?? this.voterIdNumber,
        passportNumber: passportNumber ?? this.passportNumber,
      );
}

// ─── Education ────────────────────────────────────────────────────────────────

class TenthInfo {
  final String? board;
  final String? rollNumber;
  final String? passingYear;
  final String? percentageOrCGPA;

  TenthInfo({this.board, this.rollNumber, this.passingYear, this.percentageOrCGPA});

  factory TenthInfo.empty() => TenthInfo();
  factory TenthInfo.fromJson(Map<String, dynamic> json) => TenthInfo(
        board: json['board'],
        rollNumber: json['rollNumber'],
        passingYear: json['passingYear'],
        percentageOrCGPA: json['percentageOrCGPA'],
      );

  Map<String, dynamic> toJson() => {
        if (board != null) 'board': board,
        if (rollNumber != null) 'rollNumber': rollNumber,
        if (passingYear != null) 'passingYear': passingYear,
        if (percentageOrCGPA != null) 'percentageOrCGPA': percentageOrCGPA,
      };

  TenthInfo copyWith(
          {String? board, String? rollNumber, String? passingYear, String? percentageOrCGPA}) =>
      TenthInfo(
        board: board ?? this.board,
        rollNumber: rollNumber ?? this.rollNumber,
        passingYear: passingYear ?? this.passingYear,
        percentageOrCGPA: percentageOrCGPA ?? this.percentageOrCGPA,
      );
}

class TwelfthInfo {
  final String? board;
  final String? rollNumber;
  final String? stream;
  final String? passingYear;
  final String? percentageOrCGPA;

  TwelfthInfo({this.board, this.rollNumber, this.stream, this.passingYear, this.percentageOrCGPA});

  factory TwelfthInfo.empty() => TwelfthInfo();
  factory TwelfthInfo.fromJson(Map<String, dynamic> json) => TwelfthInfo(
        board: json['board'],
        rollNumber: json['rollNumber'],
        stream: json['stream'],
        passingYear: json['passingYear'],
        percentageOrCGPA: json['percentageOrCGPA'],
      );

  Map<String, dynamic> toJson() => {
        if (board != null) 'board': board,
        if (rollNumber != null) 'rollNumber': rollNumber,
        if (stream != null) 'stream': stream,
        if (passingYear != null) 'passingYear': passingYear,
        if (percentageOrCGPA != null) 'percentageOrCGPA': percentageOrCGPA,
      };

  TwelfthInfo copyWith(
          {String? board,
          String? rollNumber,
          String? stream,
          String? passingYear,
          String? percentageOrCGPA}) =>
      TwelfthInfo(
        board: board ?? this.board,
        rollNumber: rollNumber ?? this.rollNumber,
        stream: stream ?? this.stream,
        passingYear: passingYear ?? this.passingYear,
        percentageOrCGPA: percentageOrCGPA ?? this.percentageOrCGPA,
      );
}

class GraduationInfo {
  final String? university;
  final String? degree;
  final String? stream;
  final String? passingYear;
  final String? percentageOrCGPA;

  GraduationInfo(
      {this.university, this.degree, this.stream, this.passingYear, this.percentageOrCGPA});

  factory GraduationInfo.empty() => GraduationInfo();
  factory GraduationInfo.fromJson(Map<String, dynamic> json) => GraduationInfo(
        university: json['university'],
        degree: json['degree'],
        stream: json['stream'],
        passingYear: json['passingYear'],
        percentageOrCGPA: json['percentageOrCGPA'],
      );

  Map<String, dynamic> toJson() => {
        if (university != null) 'university': university,
        if (degree != null) 'degree': degree,
        if (stream != null) 'stream': stream,
        if (passingYear != null) 'passingYear': passingYear,
        if (percentageOrCGPA != null) 'percentageOrCGPA': percentageOrCGPA,
      };

  GraduationInfo copyWith(
          {String? university,
          String? degree,
          String? stream,
          String? passingYear,
          String? percentageOrCGPA}) =>
      GraduationInfo(
        university: university ?? this.university,
        degree: degree ?? this.degree,
        stream: stream ?? this.stream,
        passingYear: passingYear ?? this.passingYear,
        percentageOrCGPA: percentageOrCGPA ?? this.percentageOrCGPA,
      );
}

class EducationInfo {
  final TenthInfo tenth;
  final TwelfthInfo twelfth;
  final GraduationInfo graduation;
  final GraduationInfo postGraduation;

  EducationInfo({
    required this.tenth,
    required this.twelfth,
    required this.graduation,
    required this.postGraduation,
  });

  factory EducationInfo.empty() => EducationInfo(
        tenth: TenthInfo.empty(),
        twelfth: TwelfthInfo.empty(),
        graduation: GraduationInfo.empty(),
        postGraduation: GraduationInfo.empty(),
      );

  factory EducationInfo.fromJson(Map<String, dynamic> json) => EducationInfo(
        tenth: TenthInfo.fromJson(json['tenth'] as Map<String, dynamic>? ?? {}),
        twelfth: TwelfthInfo.fromJson(json['twelfth'] as Map<String, dynamic>? ?? {}),
        graduation: GraduationInfo.fromJson(json['graduation'] as Map<String, dynamic>? ?? {}),
        postGraduation:
            GraduationInfo.fromJson(json['postGraduation'] as Map<String, dynamic>? ?? {}),
      );

  Map<String, dynamic> toJson() => {
        'tenth': tenth.toJson(),
        'twelfth': twelfth.toJson(),
        'graduation': graduation.toJson(),
        'postGraduation': postGraduation.toJson(),
      };

  EducationInfo copyWith({
    TenthInfo? tenth,
    TwelfthInfo? twelfth,
    GraduationInfo? graduation,
    GraduationInfo? postGraduation,
  }) =>
      EducationInfo(
        tenth: tenth ?? this.tenth,
        twelfth: twelfth ?? this.twelfth,
        graduation: graduation ?? this.graduation,
        postGraduation: postGraduation ?? this.postGraduation,
      );
}

// ─── Uploaded files (documents & assets) ────────────────────────────────────────

class UploadedFileInfo {
  final String? path;
  final String? url; // absolute URL built by backend
  final String? originalName;
  final int? sizeKB;
  final String? mimeType;

  UploadedFileInfo({
    this.path,
    this.url,
    this.originalName,
    this.sizeKB,
    this.mimeType,
  });

  factory UploadedFileInfo.fromJson(Map<String, dynamic> json) => UploadedFileInfo(
        path: json['path'],
        url: json['url'],
        originalName: json['originalName'],
        sizeKB: json['sizeKB'],
        mimeType: json['mimeType'],
      );

  Map<String, dynamic> toJson() => {
        if (path != null) 'path': path,
        if (url != null) 'url': url,
        if (originalName != null) 'originalName': originalName,
        if (sizeKB != null) 'sizeKB': sizeKB,
        if (mimeType != null) 'mimeType': mimeType,
      };
}

class UploadedFiles {
  final UploadedFileInfo? aadhaarFront;
  final UploadedFileInfo? aadhaarBack;
  final UploadedFileInfo? pan;
  final UploadedFileInfo? tenth;
  final UploadedFileInfo? twelfth;
  final UploadedFileInfo? graduation;
  final UploadedFileInfo? postGraduation;
  final UploadedFileInfo? photo;
  final UploadedFileInfo? englishSignature;
  final UploadedFileInfo? hindiSignature;

  UploadedFiles({
    this.aadhaarFront,
    this.aadhaarBack,
    this.pan,
    this.tenth,
    this.twelfth,
    this.graduation,
    this.postGraduation,
    this.photo,
    this.englishSignature,
    this.hindiSignature,
  });

  factory UploadedFiles.empty() => UploadedFiles();

  factory UploadedFiles.fromJson(Map<String, dynamic> json) => UploadedFiles(
        aadhaarFront: json['aadhaarFront'] != null
            ? UploadedFileInfo.fromJson(json['aadhaarFront'] as Map<String, dynamic>)
            : null,
        aadhaarBack: json['aadhaarBack'] != null
            ? UploadedFileInfo.fromJson(json['aadhaarBack'] as Map<String, dynamic>)
            : null,
        pan: json['pan'] != null
            ? UploadedFileInfo.fromJson(json['pan'] as Map<String, dynamic>)
            : null,
        tenth: json['tenth'] != null
            ? UploadedFileInfo.fromJson(json['tenth'] as Map<String, dynamic>)
            : null,
        twelfth: json['twelfth'] != null
            ? UploadedFileInfo.fromJson(json['twelfth'] as Map<String, dynamic>)
            : null,
        graduation: json['graduation'] != null
            ? UploadedFileInfo.fromJson(json['graduation'] as Map<String, dynamic>)
            : null,
        postGraduation: json['postGraduation'] != null
            ? UploadedFileInfo.fromJson(json['postGraduation'] as Map<String, dynamic>)
            : null,
        photo: json['photo'] != null
            ? UploadedFileInfo.fromJson(json['photo'] as Map<String, dynamic>)
            : null,
        englishSignature: json['englishSignature'] != null
            ? UploadedFileInfo.fromJson(json['englishSignature'] as Map<String, dynamic>)
            : null,
        hindiSignature: json['hindiSignature'] != null
            ? UploadedFileInfo.fromJson(json['hindiSignature'] as Map<String, dynamic>)
            : null,
      );

  Map<String, dynamic> toJson() => {
        if (aadhaarFront != null) 'aadhaarFront': aadhaarFront!.toJson(),
        if (aadhaarBack != null) 'aadhaarBack': aadhaarBack!.toJson(),
        if (pan != null) 'pan': pan!.toJson(),
        if (tenth != null) 'tenth': tenth!.toJson(),
        if (twelfth != null) 'twelfth': twelfth!.toJson(),
        if (graduation != null) 'graduation': graduation!.toJson(),
        if (postGraduation != null) 'postGraduation': postGraduation!.toJson(),
        if (photo != null) 'photo': photo!.toJson(),
        if (englishSignature != null) 'englishSignature': englishSignature!.toJson(),
        if (hindiSignature != null) 'hindiSignature': hindiSignature!.toJson(),
      };
}
