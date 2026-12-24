//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplateSubject {
  /// Returns a new [TemplateSubject] instance.
  TemplateSubject({
    required this.subjectId,
    required this.name,
    required this.model,
    required this.tasksMax,
    required this.testsMax,
    required this.finalMax,
    required this.weeklyPeriods,
    required this.inAverage,
    required this.isExtended,
    required this.locked,
    this.items = const [],
  });

  String subjectId;

  LocalizedText name;

  String model;

  int tasksMax;

  int testsMax;

  int finalMax;

  int? weeklyPeriods;

  bool inAverage;

  bool isExtended;

  bool locked;

  List<TemplateItem> items;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplateSubject &&
          other.subjectId == subjectId &&
          other.name == name &&
          other.model == model &&
          other.tasksMax == tasksMax &&
          other.testsMax == testsMax &&
          other.finalMax == finalMax &&
          other.weeklyPeriods == weeklyPeriods &&
          other.inAverage == inAverage &&
          other.isExtended == isExtended &&
          other.locked == locked &&
          _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (subjectId.hashCode) +
      (name.hashCode) +
      (model.hashCode) +
      (tasksMax.hashCode) +
      (testsMax.hashCode) +
      (finalMax.hashCode) +
      (weeklyPeriods == null ? 0 : weeklyPeriods!.hashCode) +
      (inAverage.hashCode) +
      (isExtended.hashCode) +
      (locked.hashCode) +
      (items.hashCode);

  @override
  String toString() =>
      'TemplateSubject[subjectId=$subjectId, name=$name, model=$model, tasksMax=$tasksMax, testsMax=$testsMax, finalMax=$finalMax, weeklyPeriods=$weeklyPeriods, inAverage=$inAverage, isExtended=$isExtended, locked=$locked, items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'subject_id'] = this.subjectId;
    json[r'name'] = this.name;
    json[r'model'] = this.model;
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
    json[r'locked'] = this.locked;
    json[r'items'] = this.items;
    return json;
  }

  /// Returns a new [TemplateSubject] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplateSubject? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'subject_id'),
            'Required key "TemplateSubject[subject_id]" is missing from JSON.');
        assert(json[r'subject_id'] != null,
            'Required key "TemplateSubject[subject_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "TemplateSubject[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "TemplateSubject[name]" has a null value in JSON.');
        assert(json.containsKey(r'model'),
            'Required key "TemplateSubject[model]" is missing from JSON.');
        assert(json[r'model'] != null,
            'Required key "TemplateSubject[model]" has a null value in JSON.');
        assert(json.containsKey(r'tasks_max'),
            'Required key "TemplateSubject[tasks_max]" is missing from JSON.');
        assert(json[r'tasks_max'] != null,
            'Required key "TemplateSubject[tasks_max]" has a null value in JSON.');
        assert(json.containsKey(r'tests_max'),
            'Required key "TemplateSubject[tests_max]" is missing from JSON.');
        assert(json[r'tests_max'] != null,
            'Required key "TemplateSubject[tests_max]" has a null value in JSON.');
        assert(json.containsKey(r'final_max'),
            'Required key "TemplateSubject[final_max]" is missing from JSON.');
        assert(json[r'final_max'] != null,
            'Required key "TemplateSubject[final_max]" has a null value in JSON.');
        assert(json.containsKey(r'weekly_periods'),
            'Required key "TemplateSubject[weekly_periods]" is missing from JSON.');
        assert(json.containsKey(r'in_average'),
            'Required key "TemplateSubject[in_average]" is missing from JSON.');
        assert(json[r'in_average'] != null,
            'Required key "TemplateSubject[in_average]" has a null value in JSON.');
        assert(json.containsKey(r'is_extended'),
            'Required key "TemplateSubject[is_extended]" is missing from JSON.');
        assert(json[r'is_extended'] != null,
            'Required key "TemplateSubject[is_extended]" has a null value in JSON.');
        assert(json.containsKey(r'locked'),
            'Required key "TemplateSubject[locked]" is missing from JSON.');
        assert(json[r'locked'] != null,
            'Required key "TemplateSubject[locked]" has a null value in JSON.');
        assert(json.containsKey(r'items'),
            'Required key "TemplateSubject[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "TemplateSubject[items]" has a null value in JSON.');
        return true;
      }());

      return TemplateSubject(
        subjectId: mapValueOfType<String>(json, r'subject_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        model: mapValueOfType<String>(json, r'model')!,
        tasksMax: mapValueOfType<int>(json, r'tasks_max')!,
        testsMax: mapValueOfType<int>(json, r'tests_max')!,
        finalMax: mapValueOfType<int>(json, r'final_max')!,
        weeklyPeriods: mapValueOfType<int>(json, r'weekly_periods'),
        inAverage: mapValueOfType<bool>(json, r'in_average')!,
        isExtended: mapValueOfType<bool>(json, r'is_extended')!,
        locked: mapValueOfType<bool>(json, r'locked')!,
        items: TemplateItem.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<TemplateSubject> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplateSubject>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplateSubject.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplateSubject> mapFromJson(dynamic json) {
    final map = <String, TemplateSubject>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplateSubject.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplateSubject-objects as value to a dart map
  static Map<String, List<TemplateSubject>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplateSubject>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplateSubject.listFromJson(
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
    'name',
    'model',
    'tasks_max',
    'tests_max',
    'final_max',
    'weekly_periods',
    'in_average',
    'is_extended',
    'locked',
    'items',
  };
}
