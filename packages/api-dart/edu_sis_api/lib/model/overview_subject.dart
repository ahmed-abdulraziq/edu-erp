//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OverviewSubject {
  /// Returns a new [OverviewSubject] instance.
  OverviewSubject({
    required this.planId,
    required this.subjectId,
    required this.subject,
    required this.model,
    required this.teacher,
    required this.mine,
    required this.mid,
    required this.end,
  });

  String planId;

  String subjectId;

  LocalizedText subject;

  String model;

  LocalizedText? teacher;

  bool mine;

  SheetState? mid;

  SheetState end;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverviewSubject &&
          other.planId == planId &&
          other.subjectId == subjectId &&
          other.subject == subject &&
          other.model == model &&
          other.teacher == teacher &&
          other.mine == mine &&
          other.mid == mid &&
          other.end == end;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (planId.hashCode) +
      (subjectId.hashCode) +
      (subject.hashCode) +
      (model.hashCode) +
      (teacher == null ? 0 : teacher!.hashCode) +
      (mine.hashCode) +
      (mid == null ? 0 : mid!.hashCode) +
      (end.hashCode);

  @override
  String toString() =>
      'OverviewSubject[planId=$planId, subjectId=$subjectId, subject=$subject, model=$model, teacher=$teacher, mine=$mine, mid=$mid, end=$end]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'plan_id'] = this.planId;
    json[r'subject_id'] = this.subjectId;
    json[r'subject'] = this.subject;
    json[r'model'] = this.model;
    if (this.teacher != null) {
      json[r'teacher'] = this.teacher;
    } else {
      json[r'teacher'] = null;
    }
    json[r'mine'] = this.mine;
    if (this.mid != null) {
      json[r'mid'] = this.mid;
    } else {
      json[r'mid'] = null;
    }
    json[r'end'] = this.end;
    return json;
  }

  /// Returns a new [OverviewSubject] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OverviewSubject? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan_id'),
            'Required key "OverviewSubject[plan_id]" is missing from JSON.');
        assert(json[r'plan_id'] != null,
            'Required key "OverviewSubject[plan_id]" has a null value in JSON.');
        assert(json.containsKey(r'subject_id'),
            'Required key "OverviewSubject[subject_id]" is missing from JSON.');
        assert(json[r'subject_id'] != null,
            'Required key "OverviewSubject[subject_id]" has a null value in JSON.');
        assert(json.containsKey(r'subject'),
            'Required key "OverviewSubject[subject]" is missing from JSON.');
        assert(json[r'subject'] != null,
            'Required key "OverviewSubject[subject]" has a null value in JSON.');
        assert(json.containsKey(r'model'),
            'Required key "OverviewSubject[model]" is missing from JSON.');
        assert(json[r'model'] != null,
            'Required key "OverviewSubject[model]" has a null value in JSON.');
        assert(json.containsKey(r'teacher'),
            'Required key "OverviewSubject[teacher]" is missing from JSON.');
        assert(json.containsKey(r'mine'),
            'Required key "OverviewSubject[mine]" is missing from JSON.');
        assert(json[r'mine'] != null,
            'Required key "OverviewSubject[mine]" has a null value in JSON.');
        assert(json.containsKey(r'mid'),
            'Required key "OverviewSubject[mid]" is missing from JSON.');
        assert(json.containsKey(r'end'),
            'Required key "OverviewSubject[end]" is missing from JSON.');
        assert(json[r'end'] != null,
            'Required key "OverviewSubject[end]" has a null value in JSON.');
        return true;
      }());

      return OverviewSubject(
        planId: mapValueOfType<String>(json, r'plan_id')!,
        subjectId: mapValueOfType<String>(json, r'subject_id')!,
        subject: LocalizedText.fromJson(json[r'subject'])!,
        model: mapValueOfType<String>(json, r'model')!,
        teacher: LocalizedText.fromJson(json[r'teacher']),
        mine: mapValueOfType<bool>(json, r'mine')!,
        mid: SheetState.fromJson(json[r'mid']),
        end: SheetState.fromJson(json[r'end'])!,
      );
    }
    return null;
  }

  static List<OverviewSubject> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OverviewSubject>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OverviewSubject.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OverviewSubject> mapFromJson(dynamic json) {
    final map = <String, OverviewSubject>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OverviewSubject.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OverviewSubject-objects as value to a dart map
  static Map<String, List<OverviewSubject>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OverviewSubject>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OverviewSubject.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan_id',
    'subject_id',
    'subject',
    'model',
    'teacher',
    'mine',
    'mid',
    'end',
  };
}
