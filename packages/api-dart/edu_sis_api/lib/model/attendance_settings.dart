//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceSettings {
  /// Returns a new [AttendanceSettings] instance.
  AttendanceSettings({
    required this.recordBy,
    required this.autoRemind,
    required this.autoRemindAfter,
  });

  String recordBy;

  bool autoRemind;

  int autoRemindAfter;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceSettings &&
          other.recordBy == recordBy &&
          other.autoRemind == autoRemind &&
          other.autoRemindAfter == autoRemindAfter;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (recordBy.hashCode) + (autoRemind.hashCode) + (autoRemindAfter.hashCode);

  @override
  String toString() =>
      'AttendanceSettings[recordBy=$recordBy, autoRemind=$autoRemind, autoRemindAfter=$autoRemindAfter]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'record_by'] = this.recordBy;
    json[r'auto_remind'] = this.autoRemind;
    json[r'auto_remind_after'] = this.autoRemindAfter;
    return json;
  }

  /// Returns a new [AttendanceSettings] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceSettings? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'record_by'),
            'Required key "AttendanceSettings[record_by]" is missing from JSON.');
        assert(json[r'record_by'] != null,
            'Required key "AttendanceSettings[record_by]" has a null value in JSON.');
        assert(json.containsKey(r'auto_remind'),
            'Required key "AttendanceSettings[auto_remind]" is missing from JSON.');
        assert(json[r'auto_remind'] != null,
            'Required key "AttendanceSettings[auto_remind]" has a null value in JSON.');
        assert(json.containsKey(r'auto_remind_after'),
            'Required key "AttendanceSettings[auto_remind_after]" is missing from JSON.');
        assert(json[r'auto_remind_after'] != null,
            'Required key "AttendanceSettings[auto_remind_after]" has a null value in JSON.');
        return true;
      }());

      return AttendanceSettings(
        recordBy: mapValueOfType<String>(json, r'record_by')!,
        autoRemind: mapValueOfType<bool>(json, r'auto_remind')!,
        autoRemindAfter: mapValueOfType<int>(json, r'auto_remind_after')!,
      );
    }
    return null;
  }

  static List<AttendanceSettings> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceSettings>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceSettings.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceSettings> mapFromJson(dynamic json) {
    final map = <String, AttendanceSettings>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceSettings.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceSettings-objects as value to a dart map
  static Map<String, List<AttendanceSettings>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceSettings>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceSettings.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'record_by',
    'auto_remind',
    'auto_remind_after',
  };
}
