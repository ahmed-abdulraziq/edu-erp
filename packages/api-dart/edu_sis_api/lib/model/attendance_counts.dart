//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceCounts {
  /// Returns a new [AttendanceCounts] instance.
  AttendanceCounts({
    required this.days,
    required this.present,
    required this.absent,
    required this.late_,
    required this.excused,
  });

  int days;

  int present;

  int absent;

  int late_;

  int excused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceCounts &&
          other.days == days &&
          other.present == present &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (days.hashCode) +
      (present.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode);

  @override
  String toString() =>
      'AttendanceCounts[days=$days, present=$present, absent=$absent, late_=$late_, excused=$excused]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'days'] = this.days;
    json[r'present'] = this.present;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    return json;
  }

  /// Returns a new [AttendanceCounts] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceCounts? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'days'),
            'Required key "AttendanceCounts[days]" is missing from JSON.');
        assert(json[r'days'] != null,
            'Required key "AttendanceCounts[days]" has a null value in JSON.');
        assert(json.containsKey(r'present'),
            'Required key "AttendanceCounts[present]" is missing from JSON.');
        assert(json[r'present'] != null,
            'Required key "AttendanceCounts[present]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "AttendanceCounts[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "AttendanceCounts[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "AttendanceCounts[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "AttendanceCounts[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "AttendanceCounts[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "AttendanceCounts[excused]" has a null value in JSON.');
        return true;
      }());

      return AttendanceCounts(
        days: mapValueOfType<int>(json, r'days')!,
        present: mapValueOfType<int>(json, r'present')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
      );
    }
    return null;
  }

  static List<AttendanceCounts> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceCounts>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceCounts.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceCounts> mapFromJson(dynamic json) {
    final map = <String, AttendanceCounts>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceCounts.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceCounts-objects as value to a dart map
  static Map<String, List<AttendanceCounts>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceCounts>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceCounts.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'days',
    'present',
    'absent',
    'late',
    'excused',
  };
}
