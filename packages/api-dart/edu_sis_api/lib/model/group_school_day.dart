//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupSchoolDay {
  /// Returns a new [GroupSchoolDay] instance.
  GroupSchoolDay({
    required this.schoolId,
    required this.name,
    required this.state,
    required this.day,
    required this.takenAt,
    required this.figures,
  });

  String schoolId;

  LocalizedText name;

  String state;

  DateTime? day;

  DateTime? takenAt;

  GroupFigures? figures;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupSchoolDay &&
          other.schoolId == schoolId &&
          other.name == name &&
          other.state == state &&
          other.day == day &&
          other.takenAt == takenAt &&
          other.figures == figures;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolId.hashCode) +
      (name.hashCode) +
      (state.hashCode) +
      (day == null ? 0 : day!.hashCode) +
      (takenAt == null ? 0 : takenAt!.hashCode) +
      (figures == null ? 0 : figures!.hashCode);

  @override
  String toString() =>
      'GroupSchoolDay[schoolId=$schoolId, name=$name, state=$state, day=$day, takenAt=$takenAt, figures=$figures]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school_id'] = this.schoolId;
    json[r'name'] = this.name;
    json[r'state'] = this.state;
    if (this.day != null) {
      json[r'day'] = _dateFormatter.format(this.day!);
    } else {
      json[r'day'] = null;
    }
    if (this.takenAt != null) {
      json[r'taken_at'] = this.takenAt!.toUtc().toIso8601String();
    } else {
      json[r'taken_at'] = null;
    }
    if (this.figures != null) {
      json[r'figures'] = this.figures;
    } else {
      json[r'figures'] = null;
    }
    return json;
  }

  /// Returns a new [GroupSchoolDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupSchoolDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_id'),
            'Required key "GroupSchoolDay[school_id]" is missing from JSON.');
        assert(json[r'school_id'] != null,
            'Required key "GroupSchoolDay[school_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GroupSchoolDay[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GroupSchoolDay[name]" has a null value in JSON.');
        assert(json.containsKey(r'state'),
            'Required key "GroupSchoolDay[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "GroupSchoolDay[state]" has a null value in JSON.');
        assert(json.containsKey(r'day'),
            'Required key "GroupSchoolDay[day]" is missing from JSON.');
        assert(json.containsKey(r'taken_at'),
            'Required key "GroupSchoolDay[taken_at]" is missing from JSON.');
        assert(json.containsKey(r'figures'),
            'Required key "GroupSchoolDay[figures]" is missing from JSON.');
        return true;
      }());

      return GroupSchoolDay(
        schoolId: mapValueOfType<String>(json, r'school_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        state: mapValueOfType<String>(json, r'state')!,
        day: mapDateTime(json, r'day', r''),
        takenAt: mapDateTime(json, r'taken_at', r''),
        figures: GroupFigures.fromJson(json[r'figures']),
      );
    }
    return null;
  }

  static List<GroupSchoolDay> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupSchoolDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupSchoolDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupSchoolDay> mapFromJson(dynamic json) {
    final map = <String, GroupSchoolDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupSchoolDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupSchoolDay-objects as value to a dart map
  static Map<String, List<GroupSchoolDay>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupSchoolDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupSchoolDay.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school_id',
    'name',
    'state',
    'day',
    'taken_at',
    'figures',
  };
}
