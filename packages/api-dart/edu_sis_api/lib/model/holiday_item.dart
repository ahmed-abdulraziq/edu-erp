//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HolidayItem {
  /// Returns a new [HolidayItem] instance.
  HolidayItem({
    required this.id,
    required this.name,
    required this.kind,
    required this.startsOn,
    required this.endsOn,
    required this.days,
    required this.recordedSheets,
  });

  String id;

  LocalizedText name;

  String kind;

  DateTime startsOn;

  DateTime endsOn;

  int days;

  int recordedSheets;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HolidayItem &&
          other.id == id &&
          other.name == name &&
          other.kind == kind &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn &&
          other.days == days &&
          other.recordedSheets == recordedSheets;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (name.hashCode) +
      (kind.hashCode) +
      (startsOn.hashCode) +
      (endsOn.hashCode) +
      (days.hashCode) +
      (recordedSheets.hashCode);

  @override
  String toString() =>
      'HolidayItem[id=$id, name=$name, kind=$kind, startsOn=$startsOn, endsOn=$endsOn, days=$days, recordedSheets=$recordedSheets]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    json[r'kind'] = this.kind;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    json[r'days'] = this.days;
    json[r'recorded_sheets'] = this.recordedSheets;
    return json;
  }

  /// Returns a new [HolidayItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HolidayItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "HolidayItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "HolidayItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "HolidayItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "HolidayItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "HolidayItem[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "HolidayItem[kind]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "HolidayItem[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "HolidayItem[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "HolidayItem[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "HolidayItem[ends_on]" has a null value in JSON.');
        assert(json.containsKey(r'days'),
            'Required key "HolidayItem[days]" is missing from JSON.');
        assert(json[r'days'] != null,
            'Required key "HolidayItem[days]" has a null value in JSON.');
        assert(json.containsKey(r'recorded_sheets'),
            'Required key "HolidayItem[recorded_sheets]" is missing from JSON.');
        assert(json[r'recorded_sheets'] != null,
            'Required key "HolidayItem[recorded_sheets]" has a null value in JSON.');
        return true;
      }());

      return HolidayItem(
        id: mapValueOfType<String>(json, r'id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        kind: mapValueOfType<String>(json, r'kind')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
        days: mapValueOfType<int>(json, r'days')!,
        recordedSheets: mapValueOfType<int>(json, r'recorded_sheets')!,
      );
    }
    return null;
  }

  static List<HolidayItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HolidayItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HolidayItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HolidayItem> mapFromJson(dynamic json) {
    final map = <String, HolidayItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HolidayItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HolidayItem-objects as value to a dart map
  static Map<String, List<HolidayItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HolidayItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HolidayItem.listFromJson(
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
    'name',
    'kind',
    'starts_on',
    'ends_on',
    'days',
    'recorded_sheets',
  };
}
