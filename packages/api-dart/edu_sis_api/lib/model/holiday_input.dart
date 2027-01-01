//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HolidayInput {
  /// Returns a new [HolidayInput] instance.
  HolidayInput({
    required this.name,
    required this.kind,
    required this.startsOn,
    required this.endsOn,
  });

  LocalizedText? name;

  String? kind;

  DateTime? startsOn;

  DateTime? endsOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HolidayInput &&
          other.name == name &&
          other.kind == kind &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name == null ? 0 : name!.hashCode) +
      (kind == null ? 0 : kind!.hashCode) +
      (startsOn == null ? 0 : startsOn!.hashCode) +
      (endsOn == null ? 0 : endsOn!.hashCode);

  @override
  String toString() =>
      'HolidayInput[name=$name, kind=$kind, startsOn=$startsOn, endsOn=$endsOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.startsOn != null) {
      json[r'starts_on'] = _dateFormatter.format(this.startsOn!);
    } else {
      json[r'starts_on'] = null;
    }
    if (this.endsOn != null) {
      json[r'ends_on'] = _dateFormatter.format(this.endsOn!);
    } else {
      json[r'ends_on'] = null;
    }
    return json;
  }

  /// Returns a new [HolidayInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HolidayInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "HolidayInput[name]" is missing from JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "HolidayInput[kind]" is missing from JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "HolidayInput[starts_on]" is missing from JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "HolidayInput[ends_on]" is missing from JSON.');
        return true;
      }());

      return HolidayInput(
        name: LocalizedText.fromJson(json[r'name']),
        kind: mapValueOfType<String>(json, r'kind'),
        startsOn: mapDateTime(json, r'starts_on', r''),
        endsOn: mapDateTime(json, r'ends_on', r''),
      );
    }
    return null;
  }

  static List<HolidayInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HolidayInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HolidayInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HolidayInput> mapFromJson(dynamic json) {
    final map = <String, HolidayInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HolidayInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HolidayInput-objects as value to a dart map
  static Map<String, List<HolidayInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HolidayInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HolidayInput.listFromJson(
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
    'kind',
    'starts_on',
    'ends_on',
  };
}
