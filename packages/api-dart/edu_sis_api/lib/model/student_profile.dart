//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentProfile {
  /// Returns a new [StudentProfile] instance.
  StudentProfile({
    required this.id,
    required this.studentNumber,
    required this.legalName,
    required this.birthDate,
    required this.gender,
    required this.nationality,
    required this.idType,
    required this.idNumber,
    required this.address,
    required this.status,
    required this.version,
    required this.enrollment,
    this.guardians = const [],
    this.siblings = const [],
    required this.rankAcrossGroup,
    this.history = const [],
  });

  String id;

  String studentNumber;

  LocalizedText legalName;

  DateTime birthDate;

  String gender;

  String nationality;

  String idType;

  String idNumber;

  String? address;

  String status;

  int version;

  EnrollmentInfo? enrollment;

  List<GuardianLinkItem> guardians;

  List<SiblingItem> siblings;

  bool rankAcrossGroup;

  List<StatusEntry> history;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentProfile &&
          other.id == id &&
          other.studentNumber == studentNumber &&
          other.legalName == legalName &&
          other.birthDate == birthDate &&
          other.gender == gender &&
          other.nationality == nationality &&
          other.idType == idType &&
          other.idNumber == idNumber &&
          other.address == address &&
          other.status == status &&
          other.version == version &&
          other.enrollment == enrollment &&
          _deepEquality.equals(other.guardians, guardians) &&
          _deepEquality.equals(other.siblings, siblings) &&
          other.rankAcrossGroup == rankAcrossGroup &&
          _deepEquality.equals(other.history, history);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (studentNumber.hashCode) +
      (legalName.hashCode) +
      (birthDate.hashCode) +
      (gender.hashCode) +
      (nationality.hashCode) +
      (idType.hashCode) +
      (idNumber.hashCode) +
      (address == null ? 0 : address!.hashCode) +
      (status.hashCode) +
      (version.hashCode) +
      (enrollment == null ? 0 : enrollment!.hashCode) +
      (guardians.hashCode) +
      (siblings.hashCode) +
      (rankAcrossGroup.hashCode) +
      (history.hashCode);

  @override
  String toString() =>
      'StudentProfile[id=$id, studentNumber=$studentNumber, legalName=$legalName, birthDate=$birthDate, gender=$gender, nationality=$nationality, idType=$idType, idNumber=$idNumber, address=$address, status=$status, version=$version, enrollment=$enrollment, guardians=$guardians, siblings=$siblings, rankAcrossGroup=$rankAcrossGroup, history=$history]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'student_number'] = this.studentNumber;
    json[r'legal_name'] = this.legalName;
    json[r'birth_date'] = _dateFormatter.format(this.birthDate);
    json[r'gender'] = this.gender;
    json[r'nationality'] = this.nationality;
    json[r'id_type'] = this.idType;
    json[r'id_number'] = this.idNumber;
    if (this.address != null) {
      json[r'address'] = this.address;
    } else {
      json[r'address'] = null;
    }
    json[r'status'] = this.status;
    json[r'version'] = this.version;
    if (this.enrollment != null) {
      json[r'enrollment'] = this.enrollment;
    } else {
      json[r'enrollment'] = null;
    }
    json[r'guardians'] = this.guardians;
    json[r'siblings'] = this.siblings;
    json[r'rank_across_group'] = this.rankAcrossGroup;
    json[r'history'] = this.history;
    return json;
  }

  /// Returns a new [StudentProfile] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentProfile? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StudentProfile[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StudentProfile[id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "StudentProfile[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "StudentProfile[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "StudentProfile[legal_name]" is missing from JSON.');
        assert(json[r'legal_name'] != null,
            'Required key "StudentProfile[legal_name]" has a null value in JSON.');
        assert(json.containsKey(r'birth_date'),
            'Required key "StudentProfile[birth_date]" is missing from JSON.');
        assert(json[r'birth_date'] != null,
            'Required key "StudentProfile[birth_date]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "StudentProfile[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "StudentProfile[gender]" has a null value in JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "StudentProfile[nationality]" is missing from JSON.');
        assert(json[r'nationality'] != null,
            'Required key "StudentProfile[nationality]" has a null value in JSON.');
        assert(json.containsKey(r'id_type'),
            'Required key "StudentProfile[id_type]" is missing from JSON.');
        assert(json[r'id_type'] != null,
            'Required key "StudentProfile[id_type]" has a null value in JSON.');
        assert(json.containsKey(r'id_number'),
            'Required key "StudentProfile[id_number]" is missing from JSON.');
        assert(json[r'id_number'] != null,
            'Required key "StudentProfile[id_number]" has a null value in JSON.');
        assert(json.containsKey(r'address'),
            'Required key "StudentProfile[address]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "StudentProfile[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StudentProfile[status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "StudentProfile[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "StudentProfile[version]" has a null value in JSON.');
        assert(json.containsKey(r'enrollment'),
            'Required key "StudentProfile[enrollment]" is missing from JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "StudentProfile[guardians]" is missing from JSON.');
        assert(json[r'guardians'] != null,
            'Required key "StudentProfile[guardians]" has a null value in JSON.');
        assert(json.containsKey(r'siblings'),
            'Required key "StudentProfile[siblings]" is missing from JSON.');
        assert(json[r'siblings'] != null,
            'Required key "StudentProfile[siblings]" has a null value in JSON.');
        assert(json.containsKey(r'rank_across_group'),
            'Required key "StudentProfile[rank_across_group]" is missing from JSON.');
        assert(json[r'rank_across_group'] != null,
            'Required key "StudentProfile[rank_across_group]" has a null value in JSON.');
        assert(json.containsKey(r'history'),
            'Required key "StudentProfile[history]" is missing from JSON.');
        assert(json[r'history'] != null,
            'Required key "StudentProfile[history]" has a null value in JSON.');
        return true;
      }());

      return StudentProfile(
        id: mapValueOfType<String>(json, r'id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        legalName: LocalizedText.fromJson(json[r'legal_name'])!,
        birthDate: mapDateTime(json, r'birth_date', r'')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        nationality: mapValueOfType<String>(json, r'nationality')!,
        idType: mapValueOfType<String>(json, r'id_type')!,
        idNumber: mapValueOfType<String>(json, r'id_number')!,
        address: mapValueOfType<String>(json, r'address'),
        status: mapValueOfType<String>(json, r'status')!,
        version: mapValueOfType<int>(json, r'version')!,
        enrollment: EnrollmentInfo.fromJson(json[r'enrollment']),
        guardians: GuardianLinkItem.listFromJson(json[r'guardians']),
        siblings: SiblingItem.listFromJson(json[r'siblings']),
        rankAcrossGroup: mapValueOfType<bool>(json, r'rank_across_group')!,
        history: StatusEntry.listFromJson(json[r'history']),
      );
    }
    return null;
  }

  static List<StudentProfile> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentProfile>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentProfile.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentProfile> mapFromJson(dynamic json) {
    final map = <String, StudentProfile>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentProfile.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentProfile-objects as value to a dart map
  static Map<String, List<StudentProfile>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentProfile>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentProfile.listFromJson(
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
    'student_number',
    'legal_name',
    'birth_date',
    'gender',
    'nationality',
    'id_type',
    'id_number',
    'address',
    'status',
    'version',
    'enrollment',
    'guardians',
    'siblings',
    'rank_across_group',
    'history',
  };
}
