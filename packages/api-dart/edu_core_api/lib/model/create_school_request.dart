//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateSchoolRequest {
  /// Returns a new [CreateSchoolRequest] instance.
  CreateSchoolRequest({
    required this.name,
    required this.shortCode,
    required this.timezone,
    this.campuses = const [],
  });

  LocalizedText name;

  String shortCode;

  String? timezone;

  List<CampusRequest> campuses;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateSchoolRequest &&
          other.name == name &&
          other.shortCode == shortCode &&
          other.timezone == timezone &&
          _deepEquality.equals(other.campuses, campuses);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (shortCode.hashCode) +
      (timezone == null ? 0 : timezone!.hashCode) +
      (campuses.hashCode);

  @override
  String toString() =>
      'CreateSchoolRequest[name=$name, shortCode=$shortCode, timezone=$timezone, campuses=$campuses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'short_code'] = this.shortCode;
    if (this.timezone != null) {
      json[r'timezone'] = this.timezone;
    } else {
      json[r'timezone'] = null;
    }
    json[r'campuses'] = this.campuses;
    return json;
  }

  /// Returns a new [CreateSchoolRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateSchoolRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "CreateSchoolRequest[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "CreateSchoolRequest[name]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "CreateSchoolRequest[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "CreateSchoolRequest[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'timezone'),
            'Required key "CreateSchoolRequest[timezone]" is missing from JSON.');
        assert(json.containsKey(r'campuses'),
            'Required key "CreateSchoolRequest[campuses]" is missing from JSON.');
        assert(json[r'campuses'] != null,
            'Required key "CreateSchoolRequest[campuses]" has a null value in JSON.');
        return true;
      }());

      return CreateSchoolRequest(
        name: LocalizedText.fromJson(json[r'name'])!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        timezone: mapValueOfType<String>(json, r'timezone'),
        campuses: CampusRequest.listFromJson(json[r'campuses']),
      );
    }
    return null;
  }

  static List<CreateSchoolRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateSchoolRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateSchoolRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateSchoolRequest> mapFromJson(dynamic json) {
    final map = <String, CreateSchoolRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateSchoolRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateSchoolRequest-objects as value to a dart map
  static Map<String, List<CreateSchoolRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateSchoolRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateSchoolRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'short_code',
    'timezone',
    'campuses',
  };
}
