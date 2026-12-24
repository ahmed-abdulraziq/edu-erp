//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplateSubjectInput {
  /// Returns a new [TemplateSubjectInput] instance.
  TemplateSubjectInput({
    required this.subjectId,
    required this.model,
    required this.tasksMax,
    required this.testsMax,
    required this.finalMax,
    required this.weeklyPeriods,
    required this.inAverage,
    required this.isExtended,
    this.items = const [],
  });

  String subjectId;

  String? model;

  int tasksMax;

  int testsMax;

  int finalMax;

  int? weeklyPeriods;

  bool inAverage;

  bool isExtended;

  List<TemplateItem>? items;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplateSubjectInput &&
          other.subjectId == subjectId &&
          other.model == model &&
          other.tasksMax == tasksMax &&
          other.testsMax == testsMax &&
          other.finalMax == finalMax &&
          other.weeklyPeriods == weeklyPeriods &&
          other.inAverage == inAverage &&
          other.isExtended == isExtended &&
          _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (subjectId.hashCode) +
      (model == null ? 0 : model!.hashCode) +
      (tasksMax.hashCode) +
      (testsMax.hashCode) +
      (finalMax.hashCode) +
      (weeklyPeriods == null ? 0 : weeklyPeriods!.hashCode) +
      (inAverage.hashCode) +
      (isExtended.hashCode) +
      (items == null ? 0 : items!.hashCode);

  @override
  String toString() =>
      'TemplateSubjectInput[subjectId=$subjectId, model=$model, tasksMax=$tasksMax, testsMax=$testsMax, finalMax=$finalMax, weeklyPeriods=$weeklyPeriods, inAverage=$inAverage, isExtended=$isExtended, items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'subject_id'] = this.subjectId;
    if (this.model != null) {
      json[r'model'] = this.model;
    } else {
      json[r'model'] = null;
    }
    json[r'tasks_max'] = this.tasksMax;
    json[r'tests_max'] = this.testsMax;
    json[r'final_max'] = this.finalMax;
    if (this.weeklyPeriods != null) {
      json[r'weekly_periods'] = this.weeklyPeriods;
    } else {
      json[r'weekly_periods'] = null;
    }
    json[r'in_average'] = this.inAverage;
    json[r'is_extended'] = this.isExtended;
    if (this.items != null) {
      json[r'items'] = this.items;
    } else {
      json[r'items'] = null;
    }
    return json;
  }

  /// Returns a new [TemplateSubjectInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplateSubjectInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'subject_id'),
            'Required key "TemplateSubjectInput[subject_id]" is missing from JSON.');
        assert(json[r'subject_id'] != null,
            'Required key "TemplateSubjectInput[subject_id]" has a null value in JSON.');
        assert(json.containsKey(r'model'),
            'Required key "TemplateSubjectInput[model]" is missing from JSON.');
        assert(json.containsKey(r'tasks_max'),
            'Required key "TemplateSubjectInput[tasks_max]" is missing from JSON.');
        assert(json[r'tasks_max'] != null,
            'Required key "TemplateSubjectInput[tasks_max]" has a null value in JSON.');
        assert(json.containsKey(r'tests_max'),
            'Required key "TemplateSubjectInput[tests_max]" is missing from JSON.');
        assert(json[r'tests_max'] != null,
            'Required key "TemplateSubjectInput[tests_max]" has a null value in JSON.');
        assert(json.containsKey(r'final_max'),
            'Required key "TemplateSubjectInput[final_max]" is missing from JSON.');
        assert(json[r'final_max'] != null,
            'Required key "TemplateSubjectInput[final_max]" has a null value in JSON.');
        assert(json.containsKey(r'weekly_periods'),
            'Required key "TemplateSubjectInput[weekly_periods]" is missing from JSON.');
        assert(json.containsKey(r'in_average'),
            'Required key "TemplateSubjectInput[in_average]" is missing from JSON.');
        assert(json[r'in_average'] != null,
            'Required key "TemplateSubjectInput[in_average]" has a null value in JSON.');
        assert(json.containsKey(r'is_extended'),
            'Required key "TemplateSubjectInput[is_extended]" is missing from JSON.');
        assert(json[r'is_extended'] != null,
            'Required key "TemplateSubjectInput[is_extended]" has a null value in JSON.');
        assert(json.containsKey(r'items'),
            'Required key "TemplateSubjectInput[items]" is missing from JSON.');
        return true;
      }());

      return TemplateSubjectInput(
        subjectId: mapValueOfType<String>(json, r'subject_id')!,
        model: mapValueOfType<String>(json, r'model'),
        tasksMax: mapValueOfType<int>(json, r'tasks_max')!,
        testsMax: mapValueOfType<int>(json, r'tests_max')!,
        finalMax: mapValueOfType<int>(json, r'final_max')!,
        weeklyPeriods: mapValueOfType<int>(json, r'weekly_periods'),
        inAverage: mapValueOfType<bool>(json, r'in_average')!,
        isExtended: mapValueOfType<bool>(json, r'is_extended')!,
        items: TemplateItem.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<TemplateSubjectInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplateSubjectInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplateSubjectInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplateSubjectInput> mapFromJson(dynamic json) {
    final map = <String, TemplateSubjectInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplateSubjectInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplateSubjectInput-objects as value to a dart map
  static Map<String, List<TemplateSubjectInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplateSubjectInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplateSubjectInput.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'subject_id',
    'model',
    'tasks_max',
    'tests_max',
    'final_max',
    'weekly_periods',
    'in_average',
    'is_extended',
    'items',
  };
}
