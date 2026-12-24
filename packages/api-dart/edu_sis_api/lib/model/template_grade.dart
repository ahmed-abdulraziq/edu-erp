//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplateGrade {
  /// Returns a new [TemplateGrade] instance.
  TemplateGrade({
    required this.gradeId,
    required this.name,
    required this.order,
    required this.subjects,
    required this.missingPeriods,
    required this.locked,
  });

  String gradeId;

  LocalizedText name;

  int order;

  int subjects;

  int missingPeriods;

  bool locked;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplateGrade &&
          other.gradeId == gradeId &&
          other.name == name &&
          other.order == order &&
          other.subjects == subjects &&
          other.missingPeriods == missingPeriods &&
          other.locked == locked;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (name.hashCode) +
      (order.hashCode) +
      (subjects.hashCode) +
      (missingPeriods.hashCode) +
      (locked.hashCode);

  @override
  String toString() =>
      'TemplateGrade[gradeId=$gradeId, name=$name, order=$order, subjects=$subjects, missingPeriods=$missingPeriods, locked=$locked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    json[r'name'] = this.name;
    json[r'order'] = this.order;
    json[r'subjects'] = this.subjects;
    json[r'missing_periods'] = this.missingPeriods;
    json[r'locked'] = this.locked;
    return json;
  }

  /// Returns a new [TemplateGrade] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplateGrade? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "TemplateGrade[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "TemplateGrade[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "TemplateGrade[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "TemplateGrade[name]" has a null value in JSON.');
        assert(json.containsKey(r'order'),
            'Required key "TemplateGrade[order]" is missing from JSON.');
        assert(json[r'order'] != null,
            'Required key "TemplateGrade[order]" has a null value in JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "TemplateGrade[subjects]" is missing from JSON.');
        assert(json[r'subjects'] != null,
            'Required key "TemplateGrade[subjects]" has a null value in JSON.');
        assert(json.containsKey(r'missing_periods'),
            'Required key "TemplateGrade[missing_periods]" is missing from JSON.');
        assert(json[r'missing_periods'] != null,
            'Required key "TemplateGrade[missing_periods]" has a null value in JSON.');
        assert(json.containsKey(r'locked'),
            'Required key "TemplateGrade[locked]" is missing from JSON.');
        assert(json[r'locked'] != null,
            'Required key "TemplateGrade[locked]" has a null value in JSON.');
        return true;
      }());

      return TemplateGrade(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        order: mapValueOfType<int>(json, r'order')!,
        subjects: mapValueOfType<int>(json, r'subjects')!,
        missingPeriods: mapValueOfType<int>(json, r'missing_periods')!,
        locked: mapValueOfType<bool>(json, r'locked')!,
      );
    }
    return null;
  }

  static List<TemplateGrade> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplateGrade>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplateGrade.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplateGrade> mapFromJson(dynamic json) {
    final map = <String, TemplateGrade>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplateGrade.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplateGrade-objects as value to a dart map
  static Map<String, List<TemplateGrade>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplateGrade>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplateGrade.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_id',
    'name',
    'order',
    'subjects',
    'missing_periods',
    'locked',
  };
}
