//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionYear {
  /// Returns a new [AdmissionYear] instance.
  AdmissionYear({
    required this.id,
    required this.code,
    required this.status,
    required this.startsOn,
    required this.endsOn,
  });

  String id;

  String code;

  String status;

  DateTime startsOn;

  DateTime endsOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdmissionYear &&
          other.id == id &&
          other.code == code &&
          other.status == status &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (status.hashCode) +
      (startsOn.hashCode) +
      (endsOn.hashCode);

  @override
  String toString() =>
      'AdmissionYear[id=$id, code=$code, status=$status, startsOn=$startsOn, endsOn=$endsOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'status'] = this.status;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    return json;
  }

  /// Returns a new [AdmissionYear] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionYear? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "AdmissionYear[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "AdmissionYear[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "AdmissionYear[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "AdmissionYear[code]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "AdmissionYear[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "AdmissionYear[status]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "AdmissionYear[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "AdmissionYear[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "AdmissionYear[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "AdmissionYear[ends_on]" has a null value in JSON.');
        return true;
      }());

      return AdmissionYear(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        status: mapValueOfType<String>(json, r'status')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
      );
    }
    return null;
  }

  static List<AdmissionYear> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AdmissionYear>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionYear.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionYear> mapFromJson(dynamic json) {
    final map = <String, AdmissionYear>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionYear.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionYear-objects as value to a dart map
  static Map<String, List<AdmissionYear>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AdmissionYear>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionYear.listFromJson(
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
    'code',
    'status',
    'starts_on',
    'ends_on',
  };
}
