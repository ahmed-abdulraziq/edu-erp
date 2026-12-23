//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssueBatch {
  /// Returns a new [IssueBatch] instance.
  IssueBatch({
    required this.dueOn,
    required this.issueOn,
    required this.installmentSeq,
    this.plans = const [],
    required this.students,
    required this.billed,
  });

  DateTime dueOn;

  DateTime issueOn;

  int installmentSeq;

  List<LocalizedText> plans;

  int students;

  int billed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssueBatch &&
          other.dueOn == dueOn &&
          other.issueOn == issueOn &&
          other.installmentSeq == installmentSeq &&
          _deepEquality.equals(other.plans, plans) &&
          other.students == students &&
          other.billed == billed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (dueOn.hashCode) +
      (issueOn.hashCode) +
      (installmentSeq.hashCode) +
      (plans.hashCode) +
      (students.hashCode) +
      (billed.hashCode);

  @override
  String toString() =>
      'IssueBatch[dueOn=$dueOn, issueOn=$issueOn, installmentSeq=$installmentSeq, plans=$plans, students=$students, billed=$billed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'issue_on'] = _dateFormatter.format(this.issueOn);
    json[r'installment_seq'] = this.installmentSeq;
    json[r'plans'] = this.plans;
    json[r'students'] = this.students;
    json[r'billed'] = this.billed;
    return json;
  }

  /// Returns a new [IssueBatch] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssueBatch? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'due_on'),
            'Required key "IssueBatch[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "IssueBatch[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'issue_on'),
            'Required key "IssueBatch[issue_on]" is missing from JSON.');
        assert(json[r'issue_on'] != null,
            'Required key "IssueBatch[issue_on]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "IssueBatch[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "IssueBatch[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'plans'),
            'Required key "IssueBatch[plans]" is missing from JSON.');
        assert(json[r'plans'] != null,
            'Required key "IssueBatch[plans]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "IssueBatch[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "IssueBatch[students]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "IssueBatch[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "IssueBatch[billed]" has a null value in JSON.');
        return true;
      }());

      return IssueBatch(
        dueOn: mapDateTime(json, r'due_on', r'')!,
        issueOn: mapDateTime(json, r'issue_on', r'')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        plans: LocalizedText.listFromJson(json[r'plans']),
        students: mapValueOfType<int>(json, r'students')!,
        billed: mapValueOfType<int>(json, r'billed')!,
      );
    }
    return null;
  }

  static List<IssueBatch> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssueBatch>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssueBatch.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssueBatch> mapFromJson(dynamic json) {
    final map = <String, IssueBatch>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssueBatch.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssueBatch-objects as value to a dart map
  static Map<String, List<IssueBatch>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssueBatch>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssueBatch.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'due_on',
    'issue_on',
    'installment_seq',
    'plans',
    'students',
    'billed',
  };
}
