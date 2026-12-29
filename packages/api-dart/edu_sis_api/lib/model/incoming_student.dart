//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IncomingStudent {
  /// Returns a new [IncomingStudent] instance.
  IncomingStudent({
    required this.birthDate,
    required this.gender,
    required this.nationality,
    required this.idType,
    required this.idNumber,
    required this.address,
    this.guardians = const [],
  });

  DateTime birthDate;

  String gender;

  String nationality;

  String idType;

  String idNumber;

  String? address;

  List<IncomingGuardian> guardians;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingStudent &&
          other.birthDate == birthDate &&
          other.gender == gender &&
          other.nationality == nationality &&
          other.idType == idType &&
          other.idNumber == idNumber &&
          other.address == address &&
          _deepEquality.equals(other.guardians, guardians);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (birthDate.hashCode) +
      (gender.hashCode) +
      (nationality.hashCode) +
      (idType.hashCode) +
      (idNumber.hashCode) +
      (address == null ? 0 : address!.hashCode) +
      (guardians.hashCode);

  @override
  String toString() =>
      'IncomingStudent[birthDate=$birthDate, gender=$gender, nationality=$nationality, idType=$idType, idNumber=$idNumber, address=$address, guardians=$guardians]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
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
    json[r'guardians'] = this.guardians;
    return json;
  }

  /// Returns a new [IncomingStudent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IncomingStudent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'birth_date'),
            'Required key "IncomingStudent[birth_date]" is missing from JSON.');
        assert(json[r'birth_date'] != null,
            'Required key "IncomingStudent[birth_date]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "IncomingStudent[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "IncomingStudent[gender]" has a null value in JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "IncomingStudent[nationality]" is missing from JSON.');
        assert(json[r'nationality'] != null,
            'Required key "IncomingStudent[nationality]" has a null value in JSON.');
        assert(json.containsKey(r'id_type'),
            'Required key "IncomingStudent[id_type]" is missing from JSON.');
        assert(json[r'id_type'] != null,
            'Required key "IncomingStudent[id_type]" has a null value in JSON.');
        assert(json.containsKey(r'id_number'),
            'Required key "IncomingStudent[id_number]" is missing from JSON.');
        assert(json[r'id_number'] != null,
            'Required key "IncomingStudent[id_number]" has a null value in JSON.');
        assert(json.containsKey(r'address'),
            'Required key "IncomingStudent[address]" is missing from JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "IncomingStudent[guardians]" is missing from JSON.');
        assert(json[r'guardians'] != null,
            'Required key "IncomingStudent[guardians]" has a null value in JSON.');
        return true;
      }());

      return IncomingStudent(
        birthDate: mapDateTime(json, r'birth_date', r'')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        nationality: mapValueOfType<String>(json, r'nationality')!,
        idType: mapValueOfType<String>(json, r'id_type')!,
        idNumber: mapValueOfType<String>(json, r'id_number')!,
        address: mapValueOfType<String>(json, r'address'),
        guardians: IncomingGuardian.listFromJson(json[r'guardians']),
      );
    }
    return null;
  }

  static List<IncomingStudent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IncomingStudent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IncomingStudent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IncomingStudent> mapFromJson(dynamic json) {
    final map = <String, IncomingStudent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IncomingStudent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IncomingStudent-objects as value to a dart map
  static Map<String, List<IncomingStudent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IncomingStudent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IncomingStudent.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'birth_date',
    'gender',
    'nationality',
    'id_type',
    'id_number',
    'address',
    'guardians',
  };
}
