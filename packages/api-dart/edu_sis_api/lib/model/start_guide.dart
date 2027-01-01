//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StartGuide {
  /// Returns a new [StartGuide] instance.
  StartGuide({
    required this.trial,
    required this.year,
    required this.students,
    required this.studentLimit,
    this.steps = const [],
    required this.documents,
    required this.subscribedAt,
    required this.isClosed,
  });

  bool trial;

  String? year;

  int students;

  int? studentLimit;

  List<GuideStep> steps;

  TrialDocuments documents;

  DateTime? subscribedAt;

  bool isClosed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StartGuide &&
          other.trial == trial &&
          other.year == year &&
          other.students == students &&
          other.studentLimit == studentLimit &&
          _deepEquality.equals(other.steps, steps) &&
          other.documents == documents &&
          other.subscribedAt == subscribedAt &&
          other.isClosed == isClosed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (trial.hashCode) +
      (year == null ? 0 : year!.hashCode) +
      (students.hashCode) +
      (studentLimit == null ? 0 : studentLimit!.hashCode) +
      (steps.hashCode) +
      (documents.hashCode) +
      (subscribedAt == null ? 0 : subscribedAt!.hashCode) +
      (isClosed.hashCode);

  @override
  String toString() =>
      'StartGuide[trial=$trial, year=$year, students=$students, studentLimit=$studentLimit, steps=$steps, documents=$documents, subscribedAt=$subscribedAt, isClosed=$isClosed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'trial'] = this.trial;
    if (this.year != null) {
      json[r'year'] = this.year;
    } else {
      json[r'year'] = null;
    }
    json[r'students'] = this.students;
    if (this.studentLimit != null) {
      json[r'student_limit'] = this.studentLimit;
    } else {
      json[r'student_limit'] = null;
    }
    json[r'steps'] = this.steps;
    json[r'documents'] = this.documents;
    if (this.subscribedAt != null) {
      json[r'subscribed_at'] = this.subscribedAt!.toUtc().toIso8601String();
    } else {
      json[r'subscribed_at'] = null;
    }
    json[r'is_closed'] = this.isClosed;
    return json;
  }

  /// Returns a new [StartGuide] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StartGuide? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'trial'),
            'Required key "StartGuide[trial]" is missing from JSON.');
        assert(json[r'trial'] != null,
            'Required key "StartGuide[trial]" has a null value in JSON.');
        assert(json.containsKey(r'year'),
            'Required key "StartGuide[year]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "StartGuide[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "StartGuide[students]" has a null value in JSON.');
        assert(json.containsKey(r'student_limit'),
            'Required key "StartGuide[student_limit]" is missing from JSON.');
        assert(json.containsKey(r'steps'),
            'Required key "StartGuide[steps]" is missing from JSON.');
        assert(json[r'steps'] != null,
            'Required key "StartGuide[steps]" has a null value in JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "StartGuide[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "StartGuide[documents]" has a null value in JSON.');
        assert(json.containsKey(r'subscribed_at'),
            'Required key "StartGuide[subscribed_at]" is missing from JSON.');
        assert(json.containsKey(r'is_closed'),
            'Required key "StartGuide[is_closed]" is missing from JSON.');
        assert(json[r'is_closed'] != null,
            'Required key "StartGuide[is_closed]" has a null value in JSON.');
        return true;
      }());

      return StartGuide(
        trial: mapValueOfType<bool>(json, r'trial')!,
        year: mapValueOfType<String>(json, r'year'),
        students: mapValueOfType<int>(json, r'students')!,
        studentLimit: mapValueOfType<int>(json, r'student_limit'),
        steps: GuideStep.listFromJson(json[r'steps']),
        documents: TrialDocuments.fromJson(json[r'documents'])!,
        subscribedAt: mapDateTime(json, r'subscribed_at', r''),
        isClosed: mapValueOfType<bool>(json, r'is_closed')!,
      );
    }
    return null;
  }

  static List<StartGuide> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StartGuide>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StartGuide.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StartGuide> mapFromJson(dynamic json) {
    final map = <String, StartGuide>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StartGuide.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StartGuide-objects as value to a dart map
  static Map<String, List<StartGuide>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StartGuide>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StartGuide.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'trial',
    'year',
    'students',
    'student_limit',
    'steps',
    'documents',
    'subscribed_at',
    'is_closed',
  };
}
