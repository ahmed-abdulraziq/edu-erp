//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DataSubject {
  /// Returns a new [DataSubject] instance.
  DataSubject({
    required this.studentId,
    required this.name,
    required this.enrolled,
    required this.adult,
    required this.birthDate,
    required this.gender,
    required this.nationality,
    required this.idNumber,
  });

  String? studentId;

  LocalizedText name;

  bool enrolled;

  bool adult;

  DateTime? birthDate;

  String? gender;

  String? nationality;

  String? idNumber;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataSubject &&
          other.studentId == studentId &&
          other.name == name &&
          other.enrolled == enrolled &&
          other.adult == adult &&
          other.birthDate == birthDate &&
          other.gender == gender &&
          other.nationality == nationality &&
          other.idNumber == idNumber;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId == null ? 0 : studentId!.hashCode) +
      (name.hashCode) +
      (enrolled.hashCode) +
      (adult.hashCode) +
      (birthDate == null ? 0 : birthDate!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (nationality == null ? 0 : nationality!.hashCode) +
      (idNumber == null ? 0 : idNumber!.hashCode);

  @override
  String toString() =>
      'DataSubject[studentId=$studentId, name=$name, enrolled=$enrolled, adult=$adult, birthDate=$birthDate, gender=$gender, nationality=$nationality, idNumber=$idNumber]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    json[r'name'] = this.name;
    json[r'enrolled'] = this.enrolled;
    json[r'adult'] = this.adult;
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
    if (this.idNumber != null) {
      json[r'id_number'] = this.idNumber;
    } else {
      json[r'id_number'] = null;
    }
    return json;
  }

  /// Returns a new [DataSubject] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DataSubject? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "DataSubject[student_id]" is missing from JSON.');
        assert(json.containsKey(r'name'),
            'Required key "DataSubject[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "DataSubject[name]" has a null value in JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "DataSubject[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "DataSubject[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'adult'),
            'Required key "DataSubject[adult]" is missing from JSON.');
        assert(json[r'adult'] != null,
            'Required key "DataSubject[adult]" has a null value in JSON.');
        assert(json.containsKey(r'birth_date'),
            'Required key "DataSubject[birth_date]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "DataSubject[gender]" is missing from JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "DataSubject[nationality]" is missing from JSON.');
        assert(json.containsKey(r'id_number'),
            'Required key "DataSubject[id_number]" is missing from JSON.');
        return true;
      }());

      return DataSubject(
        studentId: mapValueOfType<String>(json, r'student_id'),
        name: LocalizedText.fromJson(json[r'name'])!,
        enrolled: mapValueOfType<bool>(json, r'enrolled')!,
        adult: mapValueOfType<bool>(json, r'adult')!,
        birthDate: mapDateTime(json, r'birth_date', r''),
        gender: mapValueOfType<String>(json, r'gender'),
        nationality: mapValueOfType<String>(json, r'nationality'),
        idNumber: mapValueOfType<String>(json, r'id_number'),
      );
    }
    return null;
  }

  static List<DataSubject> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DataSubject>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DataSubject.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DataSubject> mapFromJson(dynamic json) {
    final map = <String, DataSubject>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DataSubject.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DataSubject-objects as value to a dart map
  static Map<String, List<DataSubject>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DataSubject>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DataSubject.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'name',
    'enrolled',
    'adult',
    'birth_date',
    'gender',
    'nationality',
    'id_number',
  };
}
