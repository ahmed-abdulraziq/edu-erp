//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class UpdateAttendanceSettingsRequest {
  /// Returns a new [UpdateAttendanceSettingsRequest] instance.
  UpdateAttendanceSettingsRequest({
    required this.recordBy,
    required this.autoRemind,
    required this.autoRemindAfter,
  });

  String? recordBy;

  bool? autoRemind;

  int? autoRemindAfter;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is UpdateAttendanceSettingsRequest &&
          other.recordBy == recordBy &&
          other.autoRemind == autoRemind &&
          other.autoRemindAfter == autoRemindAfter;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (recordBy == null ? 0 : recordBy!.hashCode) +
      (autoRemind == null ? 0 : autoRemind!.hashCode) +
      (autoRemindAfter == null ? 0 : autoRemindAfter!.hashCode);

  @override
  String toString() =>
      'UpdateAttendanceSettingsRequest[recordBy=$recordBy, autoRemind=$autoRemind, autoRemindAfter=$autoRemindAfter]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.recordBy != null) {
      json[r'record_by'] = this.recordBy;
    } else {
      json[r'record_by'] = null;
    }
    if (this.autoRemind != null) {
      json[r'auto_remind'] = this.autoRemind;
    } else {
      json[r'auto_remind'] = null;
    }
    if (this.autoRemindAfter != null) {
      json[r'auto_remind_after'] = this.autoRemindAfter;
    } else {
      json[r'auto_remind_after'] = null;
    }
    return json;
  }

  /// Returns a new [UpdateAttendanceSettingsRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static UpdateAttendanceSettingsRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'record_by'),
            'Required key "UpdateAttendanceSettingsRequest[record_by]" is missing from JSON.');
        assert(json.containsKey(r'auto_remind'),
            'Required key "UpdateAttendanceSettingsRequest[auto_remind]" is missing from JSON.');
        assert(json.containsKey(r'auto_remind_after'),
            'Required key "UpdateAttendanceSettingsRequest[auto_remind_after]" is missing from JSON.');
        return true;
      }());

      return UpdateAttendanceSettingsRequest(
        recordBy: mapValueOfType<String>(json, r'record_by'),
        autoRemind: mapValueOfType<bool>(json, r'auto_remind'),
        autoRemindAfter: mapValueOfType<int>(json, r'auto_remind_after'),
      );
    }
    return null;
  }

  static List<UpdateAttendanceSettingsRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <UpdateAttendanceSettingsRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = UpdateAttendanceSettingsRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, UpdateAttendanceSettingsRequest> mapFromJson(
      dynamic json) {
    final map = <String, UpdateAttendanceSettingsRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = UpdateAttendanceSettingsRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of UpdateAttendanceSettingsRequest-objects as value to a dart map
  static Map<String, List<UpdateAttendanceSettingsRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<UpdateAttendanceSettingsRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = UpdateAttendanceSettingsRequest.listFromJson(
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
