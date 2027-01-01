//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChildrenToday {
  /// Returns a new [ChildrenToday] instance.
  ChildrenToday({
    required this.date,
    required this.hijri,
    required this.isSchoolDay,
    required this.holiday,
    this.children = const [],
  });

  DateTime date;

  LocalizedText hijri;

  bool isSchoolDay;

  LocalizedText? holiday;

  List<ChildToday> children;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChildrenToday &&
          other.date == date &&
          other.hijri == hijri &&
          other.isSchoolDay == isSchoolDay &&
          other.holiday == holiday &&
          _deepEquality.equals(other.children, children);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (hijri.hashCode) +
      (isSchoolDay.hashCode) +
      (holiday == null ? 0 : holiday!.hashCode) +
      (children.hashCode);

  @override
  String toString() =>
      'ChildrenToday[date=$date, hijri=$hijri, isSchoolDay=$isSchoolDay, holiday=$holiday, children=$children]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date);
    json[r'hijri'] = this.hijri;
    json[r'is_school_day'] = this.isSchoolDay;
    if (this.holiday != null) {
      json[r'holiday'] = this.holiday;
    } else {
      json[r'holiday'] = null;
    }
    json[r'children'] = this.children;
    return json;
  }

  /// Returns a new [ChildrenToday] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChildrenToday? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'),
            'Required key "ChildrenToday[date]" is missing from JSON.');
        assert(json[r'date'] != null,
            'Required key "ChildrenToday[date]" has a null value in JSON.');
        assert(json.containsKey(r'hijri'),
            'Required key "ChildrenToday[hijri]" is missing from JSON.');
        assert(json[r'hijri'] != null,
            'Required key "ChildrenToday[hijri]" has a null value in JSON.');
        assert(json.containsKey(r'is_school_day'),
            'Required key "ChildrenToday[is_school_day]" is missing from JSON.');
        assert(json[r'is_school_day'] != null,
            'Required key "ChildrenToday[is_school_day]" has a null value in JSON.');
        assert(json.containsKey(r'holiday'),
            'Required key "ChildrenToday[holiday]" is missing from JSON.');
        assert(json.containsKey(r'children'),
            'Required key "ChildrenToday[children]" is missing from JSON.');
        assert(json[r'children'] != null,
            'Required key "ChildrenToday[children]" has a null value in JSON.');
        return true;
      }());

      return ChildrenToday(
        date: mapDateTime(json, r'date', r'')!,
        hijri: LocalizedText.fromJson(json[r'hijri'])!,
        isSchoolDay: mapValueOfType<bool>(json, r'is_school_day')!,
        holiday: LocalizedText.fromJson(json[r'holiday']),
        children: ChildToday.listFromJson(json[r'children']),
      );
    }
    return null;
  }

  static List<ChildrenToday> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ChildrenToday>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChildrenToday.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChildrenToday> mapFromJson(dynamic json) {
    final map = <String, ChildrenToday>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChildrenToday.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChildrenToday-objects as value to a dart map
  static Map<String, List<ChildrenToday>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ChildrenToday>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChildrenToday.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'hijri',
    'is_school_day',
    'holiday',
    'children',
  };
}
