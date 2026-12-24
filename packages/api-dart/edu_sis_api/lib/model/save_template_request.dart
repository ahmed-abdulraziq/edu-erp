//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SaveTemplateRequest {
  /// Returns a new [SaveTemplateRequest] instance.
  SaveTemplateRequest({
    required this.passMark,
    required this.finalMinPercent,
    required this.attendancePeriods,
    required this.conductPeriods,
    this.subjects = const [],
  });

  int passMark;

  int finalMinPercent;

  int attendancePeriods;

  int conductPeriods;

  List<TemplateSubjectInput>? subjects;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SaveTemplateRequest &&
          other.passMark == passMark &&
          other.finalMinPercent == finalMinPercent &&
          other.attendancePeriods == attendancePeriods &&
          other.conductPeriods == conductPeriods &&
          _deepEquality.equals(other.subjects, subjects);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (passMark.hashCode) +
      (finalMinPercent.hashCode) +
      (attendancePeriods.hashCode) +
      (conductPeriods.hashCode) +
      (subjects == null ? 0 : subjects!.hashCode);

  @override
  String toString() =>
      'SaveTemplateRequest[passMark=$passMark, finalMinPercent=$finalMinPercent, attendancePeriods=$attendancePeriods, conductPeriods=$conductPeriods, subjects=$subjects]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'pass_mark'] = this.passMark;
    json[r'final_min_percent'] = this.finalMinPercent;
    json[r'attendance_periods'] = this.attendancePeriods;
    json[r'conduct_periods'] = this.conductPeriods;
    if (this.subjects != null) {
      json[r'subjects'] = this.subjects;
    } else {
      json[r'subjects'] = null;
    }
    return json;
  }

  /// Returns a new [SaveTemplateRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SaveTemplateRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'pass_mark'),
            'Required key "SaveTemplateRequest[pass_mark]" is missing from JSON.');
        assert(json[r'pass_mark'] != null,
            'Required key "SaveTemplateRequest[pass_mark]" has a null value in JSON.');
        assert(json.containsKey(r'final_min_percent'),
            'Required key "SaveTemplateRequest[final_min_percent]" is missing from JSON.');
        assert(json[r'final_min_percent'] != null,
            'Required key "SaveTemplateRequest[final_min_percent]" has a null value in JSON.');
        assert(json.containsKey(r'attendance_periods'),
            'Required key "SaveTemplateRequest[attendance_periods]" is missing from JSON.');
        assert(json[r'attendance_periods'] != null,
            'Required key "SaveTemplateRequest[attendance_periods]" has a null value in JSON.');
        assert(json.containsKey(r'conduct_periods'),
            'Required key "SaveTemplateRequest[conduct_periods]" is missing from JSON.');
        assert(json[r'conduct_periods'] != null,
            'Required key "SaveTemplateRequest[conduct_periods]" has a null value in JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "SaveTemplateRequest[subjects]" is missing from JSON.');
        return true;
      }());

      return SaveTemplateRequest(
        passMark: mapValueOfType<int>(json, r'pass_mark')!,
        finalMinPercent: mapValueOfType<int>(json, r'final_min_percent')!,
        attendancePeriods: mapValueOfType<int>(json, r'attendance_periods')!,
        conductPeriods: mapValueOfType<int>(json, r'conduct_periods')!,
        subjects: TemplateSubjectInput.listFromJson(json[r'subjects']),
      );
    }
    return null;
  }

  static List<SaveTemplateRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SaveTemplateRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SaveTemplateRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SaveTemplateRequest> mapFromJson(dynamic json) {
    final map = <String, SaveTemplateRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SaveTemplateRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SaveTemplateRequest-objects as value to a dart map
  static Map<String, List<SaveTemplateRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SaveTemplateRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SaveTemplateRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'pass_mark',
    'final_min_percent',
    'attendance_periods',
    'conduct_periods',
    'subjects',
  };
}
