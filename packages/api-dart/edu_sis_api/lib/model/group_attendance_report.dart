//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupAttendanceReport {
  /// Returns a new [GroupAttendanceReport] instance.
  GroupAttendanceReport({
    required this.from,
    required this.to,
    this.rows = const [],
    required this.totals,
    this.days = const [],
  });

  DateTime from;

  DateTime to;

  List<GroupAttendanceRow> rows;

  GroupAttendanceRow totals;

  List<GroupAttendanceDay> days;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupAttendanceReport &&
          other.from == from &&
          other.to == to &&
          _deepEquality.equals(other.rows, rows) &&
          other.totals == totals &&
          _deepEquality.equals(other.days, days);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (from.hashCode) +
      (to.hashCode) +
      (rows.hashCode) +
      (totals.hashCode) +
      (days.hashCode);

  @override
  String toString() =>
      'GroupAttendanceReport[from=$from, to=$to, rows=$rows, totals=$totals, days=$days]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'from'] = _dateFormatter.format(this.from);
    json[r'to'] = _dateFormatter.format(this.to);
    json[r'rows'] = this.rows;
    json[r'totals'] = this.totals;
    json[r'days'] = this.days;
    return json;
  }

  /// Returns a new [GroupAttendanceReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupAttendanceReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from'),
            'Required key "GroupAttendanceReport[from]" is missing from JSON.');
        assert(json[r'from'] != null,
            'Required key "GroupAttendanceReport[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'),
            'Required key "GroupAttendanceReport[to]" is missing from JSON.');
        assert(json[r'to'] != null,
            'Required key "GroupAttendanceReport[to]" has a null value in JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "GroupAttendanceReport[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "GroupAttendanceReport[rows]" has a null value in JSON.');
        assert(json.containsKey(r'totals'),
            'Required key "GroupAttendanceReport[totals]" is missing from JSON.');
        assert(json[r'totals'] != null,
            'Required key "GroupAttendanceReport[totals]" has a null value in JSON.');
        assert(json.containsKey(r'days'),
            'Required key "GroupAttendanceReport[days]" is missing from JSON.');
        assert(json[r'days'] != null,
            'Required key "GroupAttendanceReport[days]" has a null value in JSON.');
        return true;
      }());

      return GroupAttendanceReport(
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        rows: GroupAttendanceRow.listFromJson(json[r'rows']),
        totals: GroupAttendanceRow.fromJson(json[r'totals'])!,
        days: GroupAttendanceDay.listFromJson(json[r'days']),
      );
    }
    return null;
  }

  static List<GroupAttendanceReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupAttendanceReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupAttendanceReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupAttendanceReport> mapFromJson(dynamic json) {
    final map = <String, GroupAttendanceReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupAttendanceReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupAttendanceReport-objects as value to a dart map
  static Map<String, List<GroupAttendanceReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupAttendanceReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupAttendanceReport.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from',
    'to',
    'rows',
    'totals',
    'days',
  };
}
