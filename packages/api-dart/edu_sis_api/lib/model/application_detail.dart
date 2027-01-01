//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplicationDetail {
  /// Returns a new [ApplicationDetail] instance.
  ApplicationDetail({
    required this.id,
    required this.number,
    required this.status,
    required this.version,
    required this.academicYearId,
    required this.academicYear,
    required this.yearStatus,
    required this.yearStartsOn,
    required this.gradeId,
    required this.grade,
    required this.data,
    required this.phone,
    required this.submittedAt,
    required this.waitingPosition,
    required this.confirmBy,
    required this.confirmedAt,
    required this.declineReason,
    required this.studentId,
    required this.deletesOn,
    required this.pool,
    this.missingDocuments = const [],
    this.files = const [],
    this.meetings = const [],
    this.steps = const [],
    required this.knownGuardian,
    this.sameChild = const [],
    required this.campus,
  });

  String id;

  String number;

  String status;

  int version;

  String academicYearId;

  String academicYear;

  String yearStatus;

  DateTime yearStartsOn;

  String gradeId;

  LocalizedText grade;

  ApplicationInput data;

  String phone;

  DateTime submittedAt;

  int? waitingPosition;

  DateTime? confirmBy;

  DateTime? confirmedAt;

  String? declineReason;

  String? studentId;

  DateTime? deletesOn;

  SeatPool? pool;

  List<RequiredDocument> missingDocuments;

  List<ApplicationFile> files;

  List<AdmissionMeeting> meetings;

  List<ApplicationStep> steps;

  KnownGuardian? knownGuardian;

  List<SameChild> sameChild;

  CampusRef? campus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplicationDetail &&
          other.id == id &&
          other.number == number &&
          other.status == status &&
          other.version == version &&
          other.academicYearId == academicYearId &&
          other.academicYear == academicYear &&
          other.yearStatus == yearStatus &&
          other.yearStartsOn == yearStartsOn &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.data == data &&
          other.phone == phone &&
          other.submittedAt == submittedAt &&
          other.waitingPosition == waitingPosition &&
          other.confirmBy == confirmBy &&
          other.confirmedAt == confirmedAt &&
          other.declineReason == declineReason &&
          other.studentId == studentId &&
          other.deletesOn == deletesOn &&
          other.pool == pool &&
          _deepEquality.equals(other.missingDocuments, missingDocuments) &&
          _deepEquality.equals(other.files, files) &&
          _deepEquality.equals(other.meetings, meetings) &&
          _deepEquality.equals(other.steps, steps) &&
          other.knownGuardian == knownGuardian &&
          _deepEquality.equals(other.sameChild, sameChild) &&
          other.campus == campus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (status.hashCode) +
      (version.hashCode) +
      (academicYearId.hashCode) +
      (academicYear.hashCode) +
      (yearStatus.hashCode) +
      (yearStartsOn.hashCode) +
      (gradeId.hashCode) +
      (grade.hashCode) +
      (data.hashCode) +
      (phone.hashCode) +
      (submittedAt.hashCode) +
      (waitingPosition == null ? 0 : waitingPosition!.hashCode) +
      (confirmBy == null ? 0 : confirmBy!.hashCode) +
      (confirmedAt == null ? 0 : confirmedAt!.hashCode) +
      (declineReason == null ? 0 : declineReason!.hashCode) +
      (studentId == null ? 0 : studentId!.hashCode) +
      (deletesOn == null ? 0 : deletesOn!.hashCode) +
      (pool == null ? 0 : pool!.hashCode) +
      (missingDocuments.hashCode) +
      (files.hashCode) +
      (meetings.hashCode) +
      (steps.hashCode) +
      (knownGuardian == null ? 0 : knownGuardian!.hashCode) +
      (sameChild.hashCode) +
      (campus == null ? 0 : campus!.hashCode);

  @override
  String toString() =>
      'ApplicationDetail[id=$id, number=$number, status=$status, version=$version, academicYearId=$academicYearId, academicYear=$academicYear, yearStatus=$yearStatus, yearStartsOn=$yearStartsOn, gradeId=$gradeId, grade=$grade, data=$data, phone=$phone, submittedAt=$submittedAt, waitingPosition=$waitingPosition, confirmBy=$confirmBy, confirmedAt=$confirmedAt, declineReason=$declineReason, studentId=$studentId, deletesOn=$deletesOn, pool=$pool, missingDocuments=$missingDocuments, files=$files, meetings=$meetings, steps=$steps, knownGuardian=$knownGuardian, sameChild=$sameChild, campus=$campus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'status'] = this.status;
    json[r'version'] = this.version;
    json[r'academic_year_id'] = this.academicYearId;
    json[r'academic_year'] = this.academicYear;
    json[r'year_status'] = this.yearStatus;
    json[r'year_starts_on'] = _dateFormatter.format(this.yearStartsOn);
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'data'] = this.data;
    json[r'phone'] = this.phone;
    json[r'submitted_at'] = this.submittedAt.toUtc().toIso8601String();
    if (this.waitingPosition != null) {
      json[r'waiting_position'] = this.waitingPosition;
    } else {
      json[r'waiting_position'] = null;
    }
    if (this.confirmBy != null) {
      json[r'confirm_by'] = _dateFormatter.format(this.confirmBy!);
    } else {
      json[r'confirm_by'] = null;
    }
    if (this.confirmedAt != null) {
      json[r'confirmed_at'] = this.confirmedAt!.toUtc().toIso8601String();
    } else {
      json[r'confirmed_at'] = null;
    }
    if (this.declineReason != null) {
      json[r'decline_reason'] = this.declineReason;
    } else {
      json[r'decline_reason'] = null;
    }
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.deletesOn != null) {
      json[r'deletes_on'] = _dateFormatter.format(this.deletesOn!);
    } else {
      json[r'deletes_on'] = null;
    }
    if (this.pool != null) {
      json[r'pool'] = this.pool;
    } else {
      json[r'pool'] = null;
    }
    json[r'missing_documents'] = this.missingDocuments;
    json[r'files'] = this.files;
    json[r'meetings'] = this.meetings;
    json[r'steps'] = this.steps;
    if (this.knownGuardian != null) {
      json[r'known_guardian'] = this.knownGuardian;
    } else {
      json[r'known_guardian'] = null;
    }
    json[r'same_child'] = this.sameChild;
    if (this.campus != null) {
      json[r'campus'] = this.campus;
    } else {
      json[r'campus'] = null;
    }
    return json;
  }

  /// Returns a new [ApplicationDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplicationDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "ApplicationDetail[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "ApplicationDetail[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "ApplicationDetail[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "ApplicationDetail[number]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "ApplicationDetail[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "ApplicationDetail[status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "ApplicationDetail[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "ApplicationDetail[version]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year_id'),
            'Required key "ApplicationDetail[academic_year_id]" is missing from JSON.');
        assert(json[r'academic_year_id'] != null,
            'Required key "ApplicationDetail[academic_year_id]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "ApplicationDetail[academic_year]" is missing from JSON.');
        assert(json[r'academic_year'] != null,
            'Required key "ApplicationDetail[academic_year]" has a null value in JSON.');
        assert(json.containsKey(r'year_status'),
            'Required key "ApplicationDetail[year_status]" is missing from JSON.');
        assert(json[r'year_status'] != null,
            'Required key "ApplicationDetail[year_status]" has a null value in JSON.');
        assert(json.containsKey(r'year_starts_on'),
            'Required key "ApplicationDetail[year_starts_on]" is missing from JSON.');
        assert(json[r'year_starts_on'] != null,
            'Required key "ApplicationDetail[year_starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "ApplicationDetail[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "ApplicationDetail[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "ApplicationDetail[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "ApplicationDetail[grade]" has a null value in JSON.');
        assert(json.containsKey(r'data'),
            'Required key "ApplicationDetail[data]" is missing from JSON.');
        assert(json[r'data'] != null,
            'Required key "ApplicationDetail[data]" has a null value in JSON.');
        assert(json.containsKey(r'phone'),
            'Required key "ApplicationDetail[phone]" is missing from JSON.');
        assert(json[r'phone'] != null,
            'Required key "ApplicationDetail[phone]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "ApplicationDetail[submitted_at]" is missing from JSON.');
        assert(json[r'submitted_at'] != null,
            'Required key "ApplicationDetail[submitted_at]" has a null value in JSON.');
        assert(json.containsKey(r'waiting_position'),
            'Required key "ApplicationDetail[waiting_position]" is missing from JSON.');
        assert(json.containsKey(r'confirm_by'),
            'Required key "ApplicationDetail[confirm_by]" is missing from JSON.');
        assert(json.containsKey(r'confirmed_at'),
            'Required key "ApplicationDetail[confirmed_at]" is missing from JSON.');
        assert(json.containsKey(r'decline_reason'),
            'Required key "ApplicationDetail[decline_reason]" is missing from JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "ApplicationDetail[student_id]" is missing from JSON.');
        assert(json.containsKey(r'deletes_on'),
            'Required key "ApplicationDetail[deletes_on]" is missing from JSON.');
        assert(json.containsKey(r'pool'),
            'Required key "ApplicationDetail[pool]" is missing from JSON.');
        assert(json.containsKey(r'missing_documents'),
            'Required key "ApplicationDetail[missing_documents]" is missing from JSON.');
        assert(json[r'missing_documents'] != null,
            'Required key "ApplicationDetail[missing_documents]" has a null value in JSON.');
        assert(json.containsKey(r'files'),
            'Required key "ApplicationDetail[files]" is missing from JSON.');
        assert(json[r'files'] != null,
            'Required key "ApplicationDetail[files]" has a null value in JSON.');
        assert(json.containsKey(r'meetings'),
            'Required key "ApplicationDetail[meetings]" is missing from JSON.');
        assert(json[r'meetings'] != null,
            'Required key "ApplicationDetail[meetings]" has a null value in JSON.');
        assert(json.containsKey(r'steps'),
            'Required key "ApplicationDetail[steps]" is missing from JSON.');
        assert(json[r'steps'] != null,
            'Required key "ApplicationDetail[steps]" has a null value in JSON.');
        assert(json.containsKey(r'known_guardian'),
            'Required key "ApplicationDetail[known_guardian]" is missing from JSON.');
        assert(json.containsKey(r'same_child'),
            'Required key "ApplicationDetail[same_child]" is missing from JSON.');
        assert(json[r'same_child'] != null,
            'Required key "ApplicationDetail[same_child]" has a null value in JSON.');
        assert(json.containsKey(r'campus'),
            'Required key "ApplicationDetail[campus]" is missing from JSON.');
        return true;
      }());

      return ApplicationDetail(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        status: mapValueOfType<String>(json, r'status')!,
        version: mapValueOfType<int>(json, r'version')!,
        academicYearId: mapValueOfType<String>(json, r'academic_year_id')!,
        academicYear: mapValueOfType<String>(json, r'academic_year')!,
        yearStatus: mapValueOfType<String>(json, r'year_status')!,
        yearStartsOn: mapDateTime(json, r'year_starts_on', r'')!,
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        data: ApplicationInput.fromJson(json[r'data'])!,
        phone: mapValueOfType<String>(json, r'phone')!,
        submittedAt: mapDateTime(json, r'submitted_at', r'')!,
        waitingPosition: mapValueOfType<int>(json, r'waiting_position'),
        confirmBy: mapDateTime(json, r'confirm_by', r''),
        confirmedAt: mapDateTime(json, r'confirmed_at', r''),
        declineReason: mapValueOfType<String>(json, r'decline_reason'),
        studentId: mapValueOfType<String>(json, r'student_id'),
        deletesOn: mapDateTime(json, r'deletes_on', r''),
        pool: SeatPool.fromJson(json[r'pool']),
        missingDocuments:
            RequiredDocument.listFromJson(json[r'missing_documents']),
        files: ApplicationFile.listFromJson(json[r'files']),
        meetings: AdmissionMeeting.listFromJson(json[r'meetings']),
        steps: ApplicationStep.listFromJson(json[r'steps']),
        knownGuardian: KnownGuardian.fromJson(json[r'known_guardian']),
        sameChild: SameChild.listFromJson(json[r'same_child']),
        campus: CampusRef.fromJson(json[r'campus']),
      );
    }
    return null;
  }

  static List<ApplicationDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplicationDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplicationDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplicationDetail> mapFromJson(dynamic json) {
    final map = <String, ApplicationDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplicationDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplicationDetail-objects as value to a dart map
  static Map<String, List<ApplicationDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplicationDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplicationDetail.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'number',
    'status',
    'version',
    'academic_year_id',
    'academic_year',
    'year_status',
    'year_starts_on',
    'grade_id',
    'grade',
    'data',
    'phone',
    'submitted_at',
    'waiting_position',
    'confirm_by',
    'confirmed_at',
    'decline_reason',
    'student_id',
    'deletes_on',
    'pool',
    'missing_documents',
    'files',
    'meetings',
    'steps',
    'known_guardian',
    'same_child',
    'campus',
  };
}
