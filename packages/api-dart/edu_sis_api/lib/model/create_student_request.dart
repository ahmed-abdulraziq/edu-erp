//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateStudentRequest {
  /// Returns a new [CreateStudentRequest] instance.
  CreateStudentRequest({
    required this.legalName,
    required this.birthDate,
    required this.gender,
    required this.nationality,
    required this.idType,
    required this.idNumber,
    required this.address,
    required this.gradeId,
    required this.sectionId,
    required this.enrolledOn,
    this.guardians = const [],
    this.campusId,
  });

  LocalizedText? legalName;

  DateTime? birthDate;

  String? gender;

  String? nationality;

  String? idType;

  String? idNumber;

  String? address;

  String? gradeId;

  String? sectionId;

  DateTime? enrolledOn;

  List<GuardianInput>? guardians;

  String? campusId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateStudentRequest &&
          other.legalName == legalName &&
          other.birthDate == birthDate &&
          other.gender == gender &&
          other.nationality == nationality &&
          other.idType == idType &&
          other.idNumber == idNumber &&
          other.address == address &&
          other.gradeId == gradeId &&
          other.sectionId == sectionId &&
          other.enrolledOn == enrolledOn &&
          _deepEquality.equals(other.guardians, guardians) &&
          other.campusId == campusId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (legalName == null ? 0 : legalName!.hashCode) +
      (birthDate == null ? 0 : birthDate!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (nationality == null ? 0 : nationality!.hashCode) +
      (idType == null ? 0 : idType!.hashCode) +
      (idNumber == null ? 0 : idNumber!.hashCode) +
      (address == null ? 0 : address!.hashCode) +
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode) +
      (enrolledOn == null ? 0 : enrolledOn!.hashCode) +
      (guardians == null ? 0 : guardians!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode);

  @override
  String toString() =>
      'CreateStudentRequest[legalName=$legalName, birthDate=$birthDate, gender=$gender, nationality=$nationality, idType=$idType, idNumber=$idNumber, address=$address, gradeId=$gradeId, sectionId=$sectionId, enrolledOn=$enrolledOn, guardians=$guardians, campusId=$campusId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.legalName != null) {
      json[r'legal_name'] = this.legalName;
    } else {
      json[r'legal_name'] = null;
    }
    if (this.birthDate != null) {
      json[r'birth_date'] = _dateFormatter.format(this.birthDate!);
    } else {
      json[r'birth_date'] = null;
    }
    if (this.gender != null) {
      json[r'gender'] = this.gender;
    } else {
      json[r'gender'] = null;
    }
    if (this.nationality != null) {
      json[r'nationality'] = this.nationality;
    } else {
      json[r'nationality'] = null;
    }
    if (this.idType != null) {
      json[r'id_type'] = this.idType;
    } else {
      json[r'id_type'] = null;
    }
    if (this.idNumber != null) {
      json[r'id_number'] = this.idNumber;
    } else {
      json[r'id_number'] = null;
    }
    if (this.address != null) {
      json[r'address'] = this.address;
    } else {
      json[r'address'] = null;
    }
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    if (this.enrolledOn != null) {
      json[r'enrolled_on'] = _dateFormatter.format(this.enrolledOn!);
    } else {
      json[r'enrolled_on'] = null;
    }
    if (this.guardians != null) {
      json[r'guardians'] = this.guardians;
    } else {
      json[r'guardians'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    return json;
  }

  /// Returns a new [CreateStudentRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateStudentRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'legal_name'),
            'Required key "CreateStudentRequest[legal_name]" is missing from JSON.');
        assert(json.containsKey(r'birth_date'),
            'Required key "CreateStudentRequest[birth_date]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "CreateStudentRequest[gender]" is missing from JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "CreateStudentRequest[nationality]" is missing from JSON.');
        assert(json.containsKey(r'id_type'),
            'Required key "CreateStudentRequest[id_type]" is missing from JSON.');
        assert(json.containsKey(r'id_number'),
            'Required key "CreateStudentRequest[id_number]" is missing from JSON.');
        assert(json.containsKey(r'address'),
            'Required key "CreateStudentRequest[address]" is missing from JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "CreateStudentRequest[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "CreateStudentRequest[section_id]" is missing from JSON.');
        assert(json.containsKey(r'enrolled_on'),
            'Required key "CreateStudentRequest[enrolled_on]" is missing from JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "CreateStudentRequest[guardians]" is missing from JSON.');
        return true;
      }());

      return CreateStudentRequest(
        legalName: LocalizedText.fromJson(json[r'legal_name']),
        birthDate: mapDateTime(json, r'birth_date', r''),
        gender: mapValueOfType<String>(json, r'gender'),
        nationality: mapValueOfType<String>(json, r'nationality'),
        idType: mapValueOfType<String>(json, r'id_type'),
        idNumber: mapValueOfType<String>(json, r'id_number'),
        address: mapValueOfType<String>(json, r'address'),
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        sectionId: mapValueOfType<String>(json, r'section_id'),
        enrolledOn: mapDateTime(json, r'enrolled_on', r''),
        guardians: GuardianInput.listFromJson(json[r'guardians']),
        campusId: mapValueOfType<String>(json, r'campus_id'),
      );
    }
    return null;
  }

  static List<CreateStudentRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateStudentRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateStudentRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateStudentRequest> mapFromJson(dynamic json) {
    final map = <String, CreateStudentRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateStudentRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateStudentRequest-objects as value to a dart map
  static Map<String, List<CreateStudentRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateStudentRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateStudentRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'legal_name',
    'birth_date',
    'gender',
    'nationality',
    'id_type',
    'id_number',
    'address',
    'grade_id',
    'section_id',
    'enrolled_on',
    'guardians',
  };
}
