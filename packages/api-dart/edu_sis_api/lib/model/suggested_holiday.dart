//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SuggestedHoliday {
  /// Returns a new [SuggestedHoliday] instance.
  SuggestedHoliday({
    required this.name,
    required this.startsOn,
    required this.endsOn,
  });

  LocalizedText name;

  DateTime startsOn;

  DateTime endsOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SuggestedHoliday &&
          other.name == name &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) + (startsOn.hashCode) + (endsOn.hashCode);

  @override
  String toString() =>
      'SuggestedHoliday[name=$name, startsOn=$startsOn, endsOn=$endsOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    return json;
  }

  /// Returns a new [SuggestedHoliday] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SuggestedHoliday? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "SuggestedHoliday[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SuggestedHoliday[name]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "SuggestedHoliday[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "SuggestedHoliday[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "SuggestedHoliday[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "SuggestedHoliday[ends_on]" has a null value in JSON.');
        return true;
      }());

      return SuggestedHoliday(
        name: LocalizedText.fromJson(json[r'name'])!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
      );
    }
    return null;
  }

  static List<SuggestedHoliday> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SuggestedHoliday>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SuggestedHoliday.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SuggestedHoliday> mapFromJson(dynamic json) {
    final map = <String, SuggestedHoliday>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SuggestedHoliday.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SuggestedHoliday-objects as value to a dart map
  static Map<String, List<SuggestedHoliday>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SuggestedHoliday>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SuggestedHoliday.listFromJson(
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
    'starts_on',
    'ends_on',
  };
}
