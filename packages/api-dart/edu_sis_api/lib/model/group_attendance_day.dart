//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupAttendanceDay {
  /// Returns a new [GroupAttendanceDay] instance.
  GroupAttendanceDay({
    required this.day,
    required this.entries,
    required this.present,
    required this.absent,
    required this.late_,
    required this.excused,
  });

  DateTime day;

  int entries;

  int present;

  int absent;

  int late_;

  int excused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupAttendanceDay &&
          other.day == day &&
          other.entries == entries &&
          other.present == present &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (day.hashCode) +
      (entries.hashCode) +
      (present.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode);

  @override
  String toString() =>
      'GroupAttendanceDay[day=$day, entries=$entries, present=$present, absent=$absent, late_=$late_, excused=$excused]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'day'] = _dateFormatter.format(this.day);
    json[r'entries'] = this.entries;
    json[r'present'] = this.present;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    return json;
  }

  /// Returns a new [GroupAttendanceDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupAttendanceDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'day'),
            'Required key "GroupAttendanceDay[day]" is missing from JSON.');
        assert(json[r'day'] != null,
            'Required key "GroupAttendanceDay[day]" has a null value in JSON.');
        assert(json.containsKey(r'entries'),
            'Required key "GroupAttendanceDay[entries]" is missing from JSON.');
        assert(json[r'entries'] != null,
            'Required key "GroupAttendanceDay[entries]" has a null value in JSON.');
        assert(json.containsKey(r'present'),
            'Required key "GroupAttendanceDay[present]" is missing from JSON.');
        assert(json[r'present'] != null,
            'Required key "GroupAttendanceDay[present]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "GroupAttendanceDay[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "GroupAttendanceDay[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "GroupAttendanceDay[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "GroupAttendanceDay[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "GroupAttendanceDay[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "GroupAttendanceDay[excused]" has a null value in JSON.');
        return true;
      }());

      return GroupAttendanceDay(
        day: mapDateTime(json, r'day', r'')!,
        entries: mapValueOfType<int>(json, r'entries')!,
        present: mapValueOfType<int>(json, r'present')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
      );
    }
    return null;
  }

  static List<GroupAttendanceDay> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupAttendanceDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupAttendanceDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupAttendanceDay> mapFromJson(dynamic json) {
    final map = <String, GroupAttendanceDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupAttendanceDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupAttendanceDay-objects as value to a dart map
  static Map<String, List<GroupAttendanceDay>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupAttendanceDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupAttendanceDay.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'day',
    'entries',
    'present',
    'absent',
    'late',
    'excused',
  };
}
