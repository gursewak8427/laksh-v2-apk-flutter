class Job {
  final String id;
  final String title;
  final String? organization;
  final String? deadline;
  final List<String>? tags;
  final String? status; // Backend status (kept for reference, but use computedStatus)
  final String link;
  final ParsedJobData? parsed;

  Job({
    required this.id,
    required this.title,
    this.organization,
    this.deadline,
    this.tags,
    this.status,
    required this.link,
    this.parsed,
  });

  /// Computed status based on deadline date (recalculated locally)
  /// Checks both top-level deadline and parsed.importantDates.applicationEnd
  /// Returns: 'closed' if deadline is in the past
  ///          'closing_soon' if deadline is within 7 days
  ///          'open' if deadline is more than 7 days away
  ///          'active' if no deadline is available
  String get computedStatus {
    // Try top-level deadline first
    String? deadlineToUse = deadline;
    
    // Fallback to parsed.importantDates.applicationEnd if deadline is null
    if (deadlineToUse == null && parsed?.importantDates?.applicationEnd != null) {
      deadlineToUse = parsed!.importantDates!.applicationEnd;
    }
    
    if (deadlineToUse == null) return 'active';
    
    try {
      final deadlineDate = DateTime.parse(deadlineToUse);
      final now = DateTime.now();
      final difference = deadlineDate.difference(now);
      final daysUntilDeadline = difference.inDays;
      
      if (daysUntilDeadline < 0) {
        return 'closed';
      } else if (daysUntilDeadline <= 7) {
        return 'closing_soon';
      } else {
        return 'open';
      }
    } catch (e) {
      // If parsing fails, fall back to backend status or 'active'
      return status ?? 'active';
    }
  }

  factory Job.fromJson(Map<String, dynamic> json) {
    return Job(
      id: json['_id'] ?? '',
      title: json['title'] ?? '',
      organization: json['organization'],
      deadline: json['deadline'],
      tags: json['tags'] != null ? List<String>.from(json['tags']) : null,
      status: json['status'],
      link: json['link'] ?? '',
      parsed: json['parsed'] != null
          ? ParsedJobData.fromJson(json['parsed'])
          : null,
    );
  }
}

class ParsedJobData {
  final String? title;
  final String? organization;
  final String? detailedDescription;
  final Eligibility? eligibility;
  final ImportantDates? importantDates;
  final ApplicationFee? applicationFee;
  final int? vacancies;
  final String? syllabus;
  final String? selectionProcess;
  final String? applicationLink;
  final String? officialNotificationPdf;
  final AdditionalDetails? additionalDetails;

  ParsedJobData({
    this.title,
    this.organization,
    this.detailedDescription,
    this.eligibility,
    this.importantDates,
    this.applicationFee,
    this.vacancies,
    this.syllabus,
    this.selectionProcess,
    this.applicationLink,
    this.officialNotificationPdf,
    this.additionalDetails,
  });

  factory ParsedJobData.fromJson(Map<String, dynamic> json) {
    return ParsedJobData(
      title: json['title'],
      organization: json['organization'],
      detailedDescription: json['detailed_description'],
      eligibility: json['eligibility'] != null
          ? Eligibility.fromJson(json['eligibility'])
          : null,
      importantDates: json['important_dates'] != null
          ? ImportantDates.fromJson(json['important_dates'])
          : null,
      applicationFee: json['application_fee'] != null
          ? ApplicationFee.fromJson(json['application_fee'])
          : null,
      vacancies: (json['vacancies'] as num?)?.toInt(),
      syllabus: json['syllabus'],
      selectionProcess: json['selection_process'],
      applicationLink: json['application_link'],
      officialNotificationPdf: json['official_notification_pdf'],
      additionalDetails: json['additional_details'] != null
          ? AdditionalDetails.fromJson(json['additional_details'])
          : null,
    );
  }
}

class Eligibility {
  final String? education;
  final AgeLimit? ageLimit;
  final String? nationality;

  Eligibility({
    this.education,
    this.ageLimit,
    this.nationality,
  });

  factory Eligibility.fromJson(Map<String, dynamic> json) {
    return Eligibility(
      education: json['education'],
      ageLimit: json['age_limit'] != null
          ? AgeLimit.fromJson(json['age_limit'])
          : null,
      nationality: json['nationality'],
    );
  }
}

class AgeLimit {
  final int? min;
  final int? max;

  AgeLimit({this.min, this.max});

  factory AgeLimit.fromJson(Map<String, dynamic> json) {
    return AgeLimit(
      min: (json['min'] as num?)?.toInt(),
      max: (json['max'] as num?)?.toInt(),
    );
  }
}

class ImportantDates {
  final String? applicationStart;
  final String? applicationEnd;
  final String? examDate;
  final String? admitCardRelease;
  final String? resultDate;

  ImportantDates({
    this.applicationStart,
    this.applicationEnd,
    this.examDate,
    this.admitCardRelease,
    this.resultDate,
  });

  factory ImportantDates.fromJson(Map<String, dynamic> json) {
    return ImportantDates(
      applicationStart: json['application_start'],
      applicationEnd: json['application_end'],
      examDate: json['exam_date'],
      admitCardRelease: json['admit_card_release'],
      resultDate: json['result_date'],
    );
  }
}

class ApplicationFee {
  final int? general;
  final int? scSt;
  final int? female;
  final int? others;

  ApplicationFee({
    this.general,
    this.scSt,
    this.female,
    this.others,
  });

  factory ApplicationFee.fromJson(Map<String, dynamic> json) {
    return ApplicationFee(
      general: (json['general'] as num?)?.toInt(),
      scSt: (json['sc_st'] as num?)?.toInt(),
      female: (json['female'] as num?)?.toInt(),
      others: (json['others'] as num?)?.toInt(),
    );
  }
}

class AdditionalDetails {
  final List<String>? documentsRequired;

  AdditionalDetails({this.documentsRequired});

  factory AdditionalDetails.fromJson(Map<String, dynamic> json) {
    return AdditionalDetails(
      documentsRequired: json['documents_required'] != null
          ? List<String>.from(json['documents_required'])
          : null,
    );
  }
}
