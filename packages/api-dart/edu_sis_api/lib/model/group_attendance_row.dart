//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupAttendanceRow {
  /// Returns a new [GroupAttendanceRow] instance.
  GroupAttendanceRow({
    required this.schoolId,
    required this.name,
    required this.sheets,
    required this.entries,
    required this.present,
    required this.absent,
    required this.late_,
    required this.excused,
  });

  String? schoolId;

  LocalizedText? name;

  int sheets;

  int entries;

  int present;

  int absent;

  int late_;

  int excused;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupAttendanceRow &&
          other.schoolId == schoolId &&
          other.name == name &&
          other.sheets == sheets &&
          other.entries == entries &&
          other.present == present &&
          other.absent == absent &&
          other.late_ == late_ &&
          other.excused == excused;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolId == null ? 0 : schoolId!.hashCode) +
      (name == null ? 0 : name!.hashCode) +
      (sheets.hashCode) +
      (entries.hashCode) +
      (present.hashCode) +
      (absent.hashCode) +
      (late_.hashCode) +
      (excused.hashCode);

  @override
  String toString() =>
      'GroupAttendanceRow[schoolId=$schoolId, name=$name, sheets=$sheets, entries=$entries, present=$present, absent=$absent, late_=$late_, excused=$excused]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.schoolId != null) {
      json[r'school_id'] = this.schoolId;
    } else {
      json[r'school_id'] = null;
    }
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    json[r'sheets'] = this.sheets;
    json[r'entries'] = this.entries;
    json[r'present'] = this.present;
    json[r'absent'] = this.absent;
    json[r'late'] = this.late_;
    json[r'excused'] = this.excused;
    return json;
  }

  /// Returns a new [GroupAttendanceRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupAttendanceRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_id'),
            'Required key "GroupAttendanceRow[school_id]" is missing from JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GroupAttendanceRow[name]" is missing from JSON.');
        assert(json.containsKey(r'sheets'),
            'Required key "GroupAttendanceRow[sheets]" is missing from JSON.');
        assert(json[r'sheets'] != null,
            'Required key "GroupAttendanceRow[sheets]" has a null value in JSON.');
        assert(json.containsKey(r'entries'),
            'Required key "GroupAttendanceRow[entries]" is missing from JSON.');
        assert(json[r'entries'] != null,
            'Required key "GroupAttendanceRow[entries]" has a null value in JSON.');
        assert(json.containsKey(r'present'),
            'Required key "GroupAttendanceRow[present]" is missing from JSON.');
        assert(json[r'present'] != null,
            'Required key "GroupAttendanceRow[present]" has a null value in JSON.');
        assert(json.containsKey(r'absent'),
            'Required key "GroupAttendanceRow[absent]" is missing from JSON.');
        assert(json[r'absent'] != null,
            'Required key "GroupAttendanceRow[absent]" has a null value in JSON.');
        assert(json.containsKey(r'late'),
            'Required key "GroupAttendanceRow[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "GroupAttendanceRow[late]" has a null value in JSON.');
        assert(json.containsKey(r'excused'),
            'Required key "GroupAttendanceRow[excused]" is missing from JSON.');
        assert(json[r'excused'] != null,
            'Required key "GroupAttendanceRow[excused]" has a null value in JSON.');
        return true;
      }());

      return GroupAttendanceRow(
        schoolId: mapValueOfType<String>(json, r'school_id'),
        name: LocalizedText.fromJson(json[r'name']),
        sheets: mapValueOfType<int>(json, r'sheets')!,
        entries: mapValueOfType<int>(json, r'entries')!,
        present: mapValueOfType<int>(json, r'present')!,
        absent: mapValueOfType<int>(json, r'absent')!,
        late_: mapValueOfType<int>(json, r'late')!,
        excused: mapValueOfType<int>(json, r'excused')!,
      );
    }
    return null;
  }

  static List<GroupAttendanceRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupAttendanceRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupAttendanceRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupAttendanceRow> mapFromJson(dynamic json) {
    final map = <String, GroupAttendanceRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupAttendanceRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupAttendanceRow-objects as value to a dart map
  static Map<String, List<GroupAttendanceRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupAttendanceRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupAttendanceRow.listFromJson(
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
    'sheets',
    'entries',
    'present',
    'absent',
    'late',
    'excused',
  };
}
