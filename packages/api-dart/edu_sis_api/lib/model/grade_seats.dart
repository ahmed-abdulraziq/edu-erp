//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeSeats {
  /// Returns a new [GradeSeats] instance.
  GradeSeats({
    required this.gradeId,
    required this.grade,
    required this.gradeOrder,
    required this.boys,
    required this.girls,
    required this.mixed,
    required this.needsMeeting,
    required this.suggestedBoys,
    required this.suggestedGirls,
    required this.suggestedMixed,
    this.campusId,
  });

  String gradeId;

  LocalizedText? grade;

  int gradeOrder;

  int? boys;

  int? girls;

  int? mixed;

  bool needsMeeting;

  int? suggestedBoys;

  int? suggestedGirls;

  int? suggestedMixed;

  String? campusId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeSeats &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.gradeOrder == gradeOrder &&
          other.boys == boys &&
          other.girls == girls &&
          other.mixed == mixed &&
          other.needsMeeting == needsMeeting &&
          other.suggestedBoys == suggestedBoys &&
          other.suggestedGirls == suggestedGirls &&
          other.suggestedMixed == suggestedMixed &&
          other.campusId == campusId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (gradeOrder.hashCode) +
      (boys == null ? 0 : boys!.hashCode) +
      (girls == null ? 0 : girls!.hashCode) +
      (mixed == null ? 0 : mixed!.hashCode) +
      (needsMeeting.hashCode) +
      (suggestedBoys == null ? 0 : suggestedBoys!.hashCode) +
      (suggestedGirls == null ? 0 : suggestedGirls!.hashCode) +
      (suggestedMixed == null ? 0 : suggestedMixed!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode);

  @override
  String toString() =>
      'GradeSeats[gradeId=$gradeId, grade=$grade, gradeOrder=$gradeOrder, boys=$boys, girls=$girls, mixed=$mixed, needsMeeting=$needsMeeting, suggestedBoys=$suggestedBoys, suggestedGirls=$suggestedGirls, suggestedMixed=$suggestedMixed, campusId=$campusId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    json[r'grade_order'] = this.gradeOrder;
    if (this.boys != null) {
      json[r'boys'] = this.boys;
    } else {
      json[r'boys'] = null;
    }
    if (this.girls != null) {
      json[r'girls'] = this.girls;
    } else {
      json[r'girls'] = null;
    }
    if (this.mixed != null) {
      json[r'mixed'] = this.mixed;
    } else {
      json[r'mixed'] = null;
    }
    json[r'needs_meeting'] = this.needsMeeting;
    if (this.suggestedBoys != null) {
      json[r'suggested_boys'] = this.suggestedBoys;
    } else {
      json[r'suggested_boys'] = null;
    }
    if (this.suggestedGirls != null) {
      json[r'suggested_girls'] = this.suggestedGirls;
    } else {
      json[r'suggested_girls'] = null;
    }
    if (this.suggestedMixed != null) {
      json[r'suggested_mixed'] = this.suggestedMixed;
    } else {
      json[r'suggested_mixed'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    return json;
  }

  /// Returns a new [GradeSeats] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeSeats? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "GradeSeats[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "GradeSeats[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "GradeSeats[grade]" is missing from JSON.');
        assert(json.containsKey(r'grade_order'),
            'Required key "GradeSeats[grade_order]" is missing from JSON.');
        assert(json[r'grade_order'] != null,
            'Required key "GradeSeats[grade_order]" has a null value in JSON.');
        assert(json.containsKey(r'boys'),
            'Required key "GradeSeats[boys]" is missing from JSON.');
        assert(json.containsKey(r'girls'),
            'Required key "GradeSeats[girls]" is missing from JSON.');
        assert(json.containsKey(r'mixed'),
            'Required key "GradeSeats[mixed]" is missing from JSON.');
        assert(json.containsKey(r'needs_meeting'),
            'Required key "GradeSeats[needs_meeting]" is missing from JSON.');
        assert(json[r'needs_meeting'] != null,
            'Required key "GradeSeats[needs_meeting]" has a null value in JSON.');
        assert(json.containsKey(r'suggested_boys'),
            'Required key "GradeSeats[suggested_boys]" is missing from JSON.');
        assert(json.containsKey(r'suggested_girls'),
            'Required key "GradeSeats[suggested_girls]" is missing from JSON.');
        assert(json.containsKey(r'suggested_mixed'),
            'Required key "GradeSeats[suggested_mixed]" is missing from JSON.');
        return true;
      }());

      return GradeSeats(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade']),
        gradeOrder: mapValueOfType<int>(json, r'grade_order')!,
        boys: mapValueOfType<int>(json, r'boys'),
        girls: mapValueOfType<int>(json, r'girls'),
        mixed: mapValueOfType<int>(json, r'mixed'),
        needsMeeting: mapValueOfType<bool>(json, r'needs_meeting')!,
        suggestedBoys: mapValueOfType<int>(json, r'suggested_boys'),
        suggestedGirls: mapValueOfType<int>(json, r'suggested_girls'),
        suggestedMixed: mapValueOfType<int>(json, r'suggested_mixed'),
        campusId: mapValueOfType<String>(json, r'campus_id'),
      );
    }
    return null;
  }

  static List<GradeSeats> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeSeats>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeSeats.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeSeats> mapFromJson(dynamic json) {
    final map = <String, GradeSeats>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeSeats.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeSeats-objects as value to a dart map
  static Map<String, List<GradeSeats>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeSeats>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeSeats.listFromJson(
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
    'boys',
    'girls',
    'mixed',
    'needs_meeting',
    'suggested_boys',
    'suggested_girls',
    'suggested_mixed',
  };
}
