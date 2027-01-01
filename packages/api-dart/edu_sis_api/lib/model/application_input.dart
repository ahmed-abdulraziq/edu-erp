//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplicationInput {
  /// Returns a new [ApplicationInput] instance.
  ApplicationInput({
    required this.academicYearId,
    required this.gradeId,
    required this.legalName,
    required this.birthDate,
    required this.gender,
    required this.nationality,
    required this.idType,
    required this.idNumber,
    required this.address,
    required this.previousSchool,
    required this.guardianName,
    required this.relationship,
    required this.email,
    required this.secondName,
    required this.secondRelationship,
    required this.secondPhone,
    required this.payer,
    required this.note,
    required this.locale,
    required this.version,
    this.campusId,
  });

  String? academicYearId;

  String? gradeId;

  LocalizedText? legalName;

  DateTime? birthDate;

  String? gender;

  String? nationality;

  String? idType;

  String? idNumber;

  String? address;

  String? previousSchool;

  LocalizedText? guardianName;

  String? relationship;

  String? email;

  LocalizedText? secondName;

  String? secondRelationship;

  String? secondPhone;

  String? payer;

  String? note;

  String? locale;

  int? version;

  String? campusId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplicationInput &&
          other.academicYearId == academicYearId &&
          other.gradeId == gradeId &&
          other.legalName == legalName &&
          other.birthDate == birthDate &&
          other.gender == gender &&
          other.nationality == nationality &&
          other.idType == idType &&
          other.idNumber == idNumber &&
          other.address == address &&
          other.previousSchool == previousSchool &&
          other.guardianName == guardianName &&
          other.relationship == relationship &&
          other.email == email &&
          other.secondName == secondName &&
          other.secondRelationship == secondRelationship &&
          other.secondPhone == secondPhone &&
          other.payer == payer &&
          other.note == note &&
          other.locale == locale &&
          other.version == version &&
          other.campusId == campusId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (academicYearId == null ? 0 : academicYearId!.hashCode) +
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (legalName == null ? 0 : legalName!.hashCode) +
      (birthDate == null ? 0 : birthDate!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (nationality == null ? 0 : nationality!.hashCode) +
      (idType == null ? 0 : idType!.hashCode) +
      (idNumber == null ? 0 : idNumber!.hashCode) +
      (address == null ? 0 : address!.hashCode) +
      (previousSchool == null ? 0 : previousSchool!.hashCode) +
      (guardianName == null ? 0 : guardianName!.hashCode) +
      (relationship == null ? 0 : relationship!.hashCode) +
      (email == null ? 0 : email!.hashCode) +
      (secondName == null ? 0 : secondName!.hashCode) +
      (secondRelationship == null ? 0 : secondRelationship!.hashCode) +
      (secondPhone == null ? 0 : secondPhone!.hashCode) +
      (payer == null ? 0 : payer!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (locale == null ? 0 : locale!.hashCode) +
      (version == null ? 0 : version!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode);

  @override
  String toString() =>
      'ApplicationInput[academicYearId=$academicYearId, gradeId=$gradeId, legalName=$legalName, birthDate=$birthDate, gender=$gender, nationality=$nationality, idType=$idType, idNumber=$idNumber, address=$address, previousSchool=$previousSchool, guardianName=$guardianName, relationship=$relationship, email=$email, secondName=$secondName, secondRelationship=$secondRelationship, secondPhone=$secondPhone, payer=$payer, note=$note, locale=$locale, version=$version, campusId=$campusId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.academicYearId != null) {
      json[r'academic_year_id'] = this.academicYearId;
    } else {
      json[r'academic_year_id'] = null;
    }
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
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
    if (this.previousSchool != null) {
      json[r'previous_school'] = this.previousSchool;
    } else {
      json[r'previous_school'] = null;
    }
    if (this.guardianName != null) {
      json[r'guardian_name'] = this.guardianName;
    } else {
      json[r'guardian_name'] = null;
    }
    if (this.relationship != null) {
      json[r'relationship'] = this.relationship;
    } else {
      json[r'relationship'] = null;
    }
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    if (this.secondName != null) {
      json[r'second_name'] = this.secondName;
    } else {
      json[r'second_name'] = null;
    }
    if (this.secondRelationship != null) {
      json[r'second_relationship'] = this.secondRelationship;
    } else {
      json[r'second_relationship'] = null;
    }
    if (this.secondPhone != null) {
      json[r'second_phone'] = this.secondPhone;
    } else {
      json[r'second_phone'] = null;
    }
    if (this.payer != null) {
      json[r'payer'] = this.payer;
    } else {
      json[r'payer'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.locale != null) {
      json[r'locale'] = this.locale;
    } else {
      json[r'locale'] = null;
    }
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    return json;
  }

  /// Returns a new [ApplicationInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplicationInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'academic_year_id'),
            'Required key "ApplicationInput[academic_year_id]" is missing from JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "ApplicationInput[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "ApplicationInput[legal_name]" is missing from JSON.');
        assert(json.containsKey(r'birth_date'),
            'Required key "ApplicationInput[birth_date]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "ApplicationInput[gender]" is missing from JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "ApplicationInput[nationality]" is missing from JSON.');
        assert(json.containsKey(r'id_type'),
            'Required key "ApplicationInput[id_type]" is missing from JSON.');
        assert(json.containsKey(r'id_number'),
            'Required key "ApplicationInput[id_number]" is missing from JSON.');
        assert(json.containsKey(r'address'),
            'Required key "ApplicationInput[address]" is missing from JSON.');
        assert(json.containsKey(r'previous_school'),
            'Required key "ApplicationInput[previous_school]" is missing from JSON.');
        assert(json.containsKey(r'guardian_name'),
            'Required key "ApplicationInput[guardian_name]" is missing from JSON.');
        assert(json.containsKey(r'relationship'),
            'Required key "ApplicationInput[relationship]" is missing from JSON.');
        assert(json.containsKey(r'email'),
            'Required key "ApplicationInput[email]" is missing from JSON.');
        assert(json.containsKey(r'second_name'),
            'Required key "ApplicationInput[second_name]" is missing from JSON.');
        assert(json.containsKey(r'second_relationship'),
            'Required key "ApplicationInput[second_relationship]" is missing from JSON.');
        assert(json.containsKey(r'second_phone'),
            'Required key "ApplicationInput[second_phone]" is missing from JSON.');
        assert(json.containsKey(r'payer'),
            'Required key "ApplicationInput[payer]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "ApplicationInput[note]" is missing from JSON.');
        assert(json.containsKey(r'locale'),
            'Required key "ApplicationInput[locale]" is missing from JSON.');
        assert(json.containsKey(r'version'),
            'Required key "ApplicationInput[version]" is missing from JSON.');
        return true;
      }());

      return ApplicationInput(
        academicYearId: mapValueOfType<String>(json, r'academic_year_id'),
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        legalName: LocalizedText.fromJson(json[r'legal_name']),
        birthDate: mapDateTime(json, r'birth_date', r''),
        gender: mapValueOfType<String>(json, r'gender'),
        nationality: mapValueOfType<String>(json, r'nationality'),
        idType: mapValueOfType<String>(json, r'id_type'),
        idNumber: mapValueOfType<String>(json, r'id_number'),
        address: mapValueOfType<String>(json, r'address'),
        previousSchool: mapValueOfType<String>(json, r'previous_school'),
        guardianName: LocalizedText.fromJson(json[r'guardian_name']),
        relationship: mapValueOfType<String>(json, r'relationship'),
        email: mapValueOfType<String>(json, r'email'),
        secondName: LocalizedText.fromJson(json[r'second_name']),
        secondRelationship:
            mapValueOfType<String>(json, r'second_relationship'),
        secondPhone: mapValueOfType<String>(json, r'second_phone'),
        payer: mapValueOfType<String>(json, r'payer'),
        note: mapValueOfType<String>(json, r'note'),
        locale: mapValueOfType<String>(json, r'locale'),
        version: mapValueOfType<int>(json, r'version'),
        campusId: mapValueOfType<String>(json, r'campus_id'),
      );
    }
    return null;
  }

  static List<ApplicationInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplicationInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplicationInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplicationInput> mapFromJson(dynamic json) {
    final map = <String, ApplicationInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplicationInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplicationInput-objects as value to a dart map
  static Map<String, List<ApplicationInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplicationInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplicationInput.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'academic_year_id',
    'grade_id',
    'legal_name',
    'birth_date',
    'gender',
    'nationality',
    'id_type',
    'id_number',
    'address',
    'previous_school',
    'guardian_name',
    'relationship',
    'email',
    'second_name',
    'second_relationship',
    'second_phone',
    'payer',
    'note',
    'locale',
    'version',
  };
}
