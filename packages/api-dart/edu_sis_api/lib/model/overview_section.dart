//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OverviewSection {
  /// Returns a new [OverviewSection] instance.
  OverviewSection({
    required this.sectionId,
    required this.code,
    required this.gender,
    required this.gradeId,
    required this.grade,
    required this.students,
    required this.conductMissing,
    required this.missingPeriods,
    this.subjects = const [],
    this.releases = const [],
    required this.retakes,
    required this.retakesApproved,
    required this.carries,
    required this.carriesApproved,
  });

  String sectionId;

  String code;

  String gender;

  String gradeId;

  LocalizedText grade;

  int students;

  int conductMissing;

  int missingPeriods;

  List<OverviewSubject> subjects;

  List<OverviewRelease> releases;

  int retakes;

  int retakesApproved;

  int carries;

  int carriesApproved;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OverviewSection &&
          other.sectionId == sectionId &&
          other.code == code &&
          other.gender == gender &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.students == students &&
          other.conductMissing == conductMissing &&
          other.missingPeriods == missingPeriods &&
          _deepEquality.equals(other.subjects, subjects) &&
          _deepEquality.equals(other.releases, releases) &&
          other.retakes == retakes &&
          other.retakesApproved == retakesApproved &&
          other.carries == carries &&
          other.carriesApproved == carriesApproved;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sectionId.hashCode) +
      (code.hashCode) +
      (gender.hashCode) +
      (gradeId.hashCode) +
      (grade.hashCode) +
      (students.hashCode) +
      (conductMissing.hashCode) +
      (missingPeriods.hashCode) +
      (subjects.hashCode) +
      (releases.hashCode) +
      (retakes.hashCode) +
      (retakesApproved.hashCode) +
      (carries.hashCode) +
      (carriesApproved.hashCode);

  @override
  String toString() =>
      'OverviewSection[sectionId=$sectionId, code=$code, gender=$gender, gradeId=$gradeId, grade=$grade, students=$students, conductMissing=$conductMissing, missingPeriods=$missingPeriods, subjects=$subjects, releases=$releases, retakes=$retakes, retakesApproved=$retakesApproved, carries=$carries, carriesApproved=$carriesApproved]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'section_id'] = this.sectionId;
    json[r'code'] = this.code;
    json[r'gender'] = this.gender;
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'students'] = this.students;
    json[r'conduct_missing'] = this.conductMissing;
    json[r'missing_periods'] = this.missingPeriods;
    json[r'subjects'] = this.subjects;
    json[r'releases'] = this.releases;
    json[r'retakes'] = this.retakes;
    json[r'retakes_approved'] = this.retakesApproved;
    json[r'carries'] = this.carries;
    json[r'carries_approved'] = this.carriesApproved;
    return json;
  }

  /// Returns a new [OverviewSection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OverviewSection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section_id'),
            'Required key "OverviewSection[section_id]" is missing from JSON.');
        assert(json[r'section_id'] != null,
            'Required key "OverviewSection[section_id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "OverviewSection[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "OverviewSection[code]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "OverviewSection[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "OverviewSection[gender]" has a null value in JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "OverviewSection[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "OverviewSection[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "OverviewSection[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "OverviewSection[grade]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "OverviewSection[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "OverviewSection[students]" has a null value in JSON.');
        assert(json.containsKey(r'conduct_missing'),
            'Required key "OverviewSection[conduct_missing]" is missing from JSON.');
        assert(json[r'conduct_missing'] != null,
            'Required key "OverviewSection[conduct_missing]" has a null value in JSON.');
        assert(json.containsKey(r'missing_periods'),
            'Required key "OverviewSection[missing_periods]" is missing from JSON.');
        assert(json[r'missing_periods'] != null,
            'Required key "OverviewSection[missing_periods]" has a null value in JSON.');
        assert(json.containsKey(r'subjects'),
            'Required key "OverviewSection[subjects]" is missing from JSON.');
        assert(json[r'subjects'] != null,
            'Required key "OverviewSection[subjects]" has a null value in JSON.');
        assert(json.containsKey(r'releases'),
            'Required key "OverviewSection[releases]" is missing from JSON.');
        assert(json[r'releases'] != null,
            'Required key "OverviewSection[releases]" has a null value in JSON.');
        assert(json.containsKey(r'retakes'),
            'Required key "OverviewSection[retakes]" is missing from JSON.');
        assert(json[r'retakes'] != null,
            'Required key "OverviewSection[retakes]" has a null value in JSON.');
        assert(json.containsKey(r'retakes_approved'),
            'Required key "OverviewSection[retakes_approved]" is missing from JSON.');
        assert(json[r'retakes_approved'] != null,
            'Required key "OverviewSection[retakes_approved]" has a null value in JSON.');
        assert(json.containsKey(r'carries'),
            'Required key "OverviewSection[carries]" is missing from JSON.');
        assert(json[r'carries'] != null,
            'Required key "OverviewSection[carries]" has a null value in JSON.');
        assert(json.containsKey(r'carries_approved'),
            'Required key "OverviewSection[carries_approved]" is missing from JSON.');
        assert(json[r'carries_approved'] != null,
            'Required key "OverviewSection[carries_approved]" has a null value in JSON.');
        return true;
      }());

      return OverviewSection(
        sectionId: mapValueOfType<String>(json, r'section_id')!,
        code: mapValueOfType<String>(json, r'code')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        students: mapValueOfType<int>(json, r'students')!,
        conductMissing: mapValueOfType<int>(json, r'conduct_missing')!,
        missingPeriods: mapValueOfType<int>(json, r'missing_periods')!,
        subjects: OverviewSubject.listFromJson(json[r'subjects']),
        releases: OverviewRelease.listFromJson(json[r'releases']),
        retakes: mapValueOfType<int>(json, r'retakes')!,
        retakesApproved: mapValueOfType<int>(json, r'retakes_approved')!,
        carries: mapValueOfType<int>(json, r'carries')!,
        carriesApproved: mapValueOfType<int>(json, r'carries_approved')!,
      );
    }
    return null;
  }

  static List<OverviewSection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OverviewSection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OverviewSection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OverviewSection> mapFromJson(dynamic json) {
    final map = <String, OverviewSection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OverviewSection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OverviewSection-objects as value to a dart map
  static Map<String, List<OverviewSection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OverviewSection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OverviewSection.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'section_id',
    'code',
    'gender',
    'grade_id',
    'grade',
    'students',
    'conduct_missing',
    'missing_periods',
    'subjects',
    'releases',
    'retakes',
    'retakes_approved',
    'carries',
    'carries_approved',
  };
}
