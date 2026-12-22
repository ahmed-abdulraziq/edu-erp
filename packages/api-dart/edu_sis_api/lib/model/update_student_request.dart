//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateStudentRequest {
  /// Returns a new [UpdateStudentRequest] instance.
  UpdateStudentRequest({
    required this.version,
    required this.legalName,
    required this.birthDate,
    required this.gender,
    required this.nationality,
    required this.idType,
    required this.idNumber,
    required this.address,
  });

  int? version;

  LocalizedText? legalName;

  DateTime? birthDate;

  String? gender;

  String? nationality;

  String? idType;

  String? idNumber;

  String? address;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateStudentRequest &&
          other.version == version &&
          other.legalName == legalName &&
          other.birthDate == birthDate &&
          other.gender == gender &&
          other.nationality == nationality &&
          other.idType == idType &&
          other.idNumber == idNumber &&
          other.address == address;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (legalName == null ? 0 : legalName!.hashCode) +
      (birthDate == null ? 0 : birthDate!.hashCode) +
      (gender == null ? 0 : gender!.hashCode) +
      (nationality == null ? 0 : nationality!.hashCode) +
      (idType == null ? 0 : idType!.hashCode) +
      (idNumber == null ? 0 : idNumber!.hashCode) +
      (address == null ? 0 : address!.hashCode);

  @override
  String toString() =>
      'UpdateStudentRequest[version=$version, legalName=$legalName, birthDate=$birthDate, gender=$gender, nationality=$nationality, idType=$idType, idNumber=$idNumber, address=$address]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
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
    return json;
  }

  /// Returns a new [UpdateStudentRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateStudentRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "UpdateStudentRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "UpdateStudentRequest[legal_name]" is missing from JSON.');
        assert(json.containsKey(r'birth_date'),
            'Required key "UpdateStudentRequest[birth_date]" is missing from JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "UpdateStudentRequest[gender]" is missing from JSON.');
        assert(json.containsKey(r'nationality'),
            'Required key "UpdateStudentRequest[nationality]" is missing from JSON.');
        assert(json.containsKey(r'id_type'),
            'Required key "UpdateStudentRequest[id_type]" is missing from JSON.');
        assert(json.containsKey(r'id_number'),
            'Required key "UpdateStudentRequest[id_number]" is missing from JSON.');
        assert(json.containsKey(r'address'),
            'Required key "UpdateStudentRequest[address]" is missing from JSON.');
        return true;
      }());

      return UpdateStudentRequest(
        version: mapValueOfType<int>(json, r'version'),
        legalName: LocalizedText.fromJson(json[r'legal_name']),
        birthDate: mapDateTime(json, r'birth_date', r''),
        gender: mapValueOfType<String>(json, r'gender'),
        nationality: mapValueOfType<String>(json, r'nationality'),
        idType: mapValueOfType<String>(json, r'id_type'),
        idNumber: mapValueOfType<String>(json, r'id_number'),
        address: mapValueOfType<String>(json, r'address'),
      );
    }
    return null;
  }

  static List<UpdateStudentRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateStudentRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateStudentRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateStudentRequest> mapFromJson(dynamic json) {
    final map = <String, UpdateStudentRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateStudentRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateStudentRequest-objects as value to a dart map
  static Map<String, List<UpdateStudentRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateStudentRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateStudentRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'legal_name',
    'birth_date',
    'gender',
    'nationality',
    'id_type',
    'id_number',
    'address',
  };
}
