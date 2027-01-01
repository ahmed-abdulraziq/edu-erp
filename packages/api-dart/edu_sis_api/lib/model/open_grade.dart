//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpenGrade {
  /// Returns a new [OpenGrade] instance.
  OpenGrade({
    required this.gradeId,
    required this.grade,
    required this.gradeOrder,
    required this.gender,
    required this.full,
    required this.needsMeeting,
    required this.campus,
  });

  String gradeId;

  LocalizedText grade;

  int gradeOrder;

  String gender;

  bool full;

  bool needsMeeting;

  CampusRef? campus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenGrade &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.gradeOrder == gradeOrder &&
          other.gender == gender &&
          other.full == full &&
          other.needsMeeting == needsMeeting &&
          other.campus == campus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (grade.hashCode) +
      (gradeOrder.hashCode) +
      (gender.hashCode) +
      (full.hashCode) +
      (needsMeeting.hashCode) +
      (campus == null ? 0 : campus!.hashCode);

  @override
  String toString() =>
      'OpenGrade[gradeId=$gradeId, grade=$grade, gradeOrder=$gradeOrder, gender=$gender, full=$full, needsMeeting=$needsMeeting, campus=$campus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'grade_order'] = this.gradeOrder;
    json[r'gender'] = this.gender;
    json[r'full'] = this.full;
    json[r'needs_meeting'] = this.needsMeeting;
    if (this.campus != null) {
      json[r'campus'] = this.campus;
    } else {
      json[r'campus'] = null;
    }
    return json;
  }

  /// Returns a new [OpenGrade] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpenGrade? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "OpenGrade[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "OpenGrade[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "OpenGrade[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "OpenGrade[grade]" has a null value in JSON.');
        assert(json.containsKey(r'grade_order'),
            'Required key "OpenGrade[grade_order]" is missing from JSON.');
        assert(json[r'grade_order'] != null,
            'Required key "OpenGrade[grade_order]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "OpenGrade[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "OpenGrade[gender]" has a null value in JSON.');
        assert(json.containsKey(r'full'),
            'Required key "OpenGrade[full]" is missing from JSON.');
        assert(json[r'full'] != null,
            'Required key "OpenGrade[full]" has a null value in JSON.');
        assert(json.containsKey(r'needs_meeting'),
            'Required key "OpenGrade[needs_meeting]" is missing from JSON.');
        assert(json[r'needs_meeting'] != null,
            'Required key "OpenGrade[needs_meeting]" has a null value in JSON.');
        assert(json.containsKey(r'campus'),
            'Required key "OpenGrade[campus]" is missing from JSON.');
        return true;
      }());

      return OpenGrade(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        gradeOrder: mapValueOfType<int>(json, r'grade_order')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        full: mapValueOfType<bool>(json, r'full')!,
        needsMeeting: mapValueOfType<bool>(json, r'needs_meeting')!,
        campus: CampusRef.fromJson(json[r'campus']),
      );
    }
    return null;
  }

  static List<OpenGrade> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpenGrade>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpenGrade.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpenGrade> mapFromJson(dynamic json) {
    final map = <String, OpenGrade>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpenGrade.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpenGrade-objects as value to a dart map
  static Map<String, List<OpenGrade>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpenGrade>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpenGrade.listFromJson(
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
    'grade',
    'grade_order',
    'gender',
    'full',
    'needs_meeting',
    'campus',
  };
}
