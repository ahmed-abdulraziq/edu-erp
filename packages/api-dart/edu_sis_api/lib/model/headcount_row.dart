//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HeadcountRow {
  /// Returns a new [HeadcountRow] instance.
  HeadcountRow({
    required this.gradeId,
    required this.grade,
    required this.sections,
    required this.capacity,
    required this.enrolled,
    required this.male,
    required this.female,
    required this.saudi,
    required this.other,
    required this.unplaced,
    required this.withdrawn,
    required this.transferred,
  });

  String? gradeId;

  LocalizedText? grade;

  int sections;

  int? capacity;

  int enrolled;

  int male;

  int female;

  int saudi;

  int other;

  int unplaced;

  int withdrawn;

  int transferred;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HeadcountRow &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.sections == sections &&
          other.capacity == capacity &&
          other.enrolled == enrolled &&
          other.male == male &&
          other.female == female &&
          other.saudi == saudi &&
          other.other == other &&
          other.unplaced == unplaced &&
          other.withdrawn == withdrawn &&
          other.transferred == transferred;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (sections.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (enrolled.hashCode) +
      (male.hashCode) +
      (female.hashCode) +
      (saudi.hashCode) +
      (other.hashCode) +
      (unplaced.hashCode) +
      (withdrawn.hashCode) +
      (transferred.hashCode);

  @override
  String toString() =>
      'HeadcountRow[gradeId=$gradeId, grade=$grade, sections=$sections, capacity=$capacity, enrolled=$enrolled, male=$male, female=$female, saudi=$saudi, other=$other, unplaced=$unplaced, withdrawn=$withdrawn, transferred=$transferred]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    json[r'sections'] = this.sections;
    if (this.capacity != null) {
      json[r'capacity'] = this.capacity;
    } else {
      json[r'capacity'] = null;
    }
    json[r'enrolled'] = this.enrolled;
    json[r'male'] = this.male;
    json[r'female'] = this.female;
    json[r'saudi'] = this.saudi;
    json[r'other'] = this.other;
    json[r'unplaced'] = this.unplaced;
    json[r'withdrawn'] = this.withdrawn;
    json[r'transferred'] = this.transferred;
    return json;
  }

  /// Returns a new [HeadcountRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HeadcountRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "HeadcountRow[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "HeadcountRow[grade]" is missing from JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "HeadcountRow[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "HeadcountRow[sections]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "HeadcountRow[capacity]" is missing from JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "HeadcountRow[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "HeadcountRow[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'male'),
            'Required key "HeadcountRow[male]" is missing from JSON.');
        assert(json[r'male'] != null,
            'Required key "HeadcountRow[male]" has a null value in JSON.');
        assert(json.containsKey(r'female'),
            'Required key "HeadcountRow[female]" is missing from JSON.');
        assert(json[r'female'] != null,
            'Required key "HeadcountRow[female]" has a null value in JSON.');
        assert(json.containsKey(r'saudi'),
            'Required key "HeadcountRow[saudi]" is missing from JSON.');
        assert(json[r'saudi'] != null,
            'Required key "HeadcountRow[saudi]" has a null value in JSON.');
        assert(json.containsKey(r'other'),
            'Required key "HeadcountRow[other]" is missing from JSON.');
        assert(json[r'other'] != null,
            'Required key "HeadcountRow[other]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "HeadcountRow[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "HeadcountRow[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'withdrawn'),
            'Required key "HeadcountRow[withdrawn]" is missing from JSON.');
        assert(json[r'withdrawn'] != null,
            'Required key "HeadcountRow[withdrawn]" has a null value in JSON.');
        assert(json.containsKey(r'transferred'),
            'Required key "HeadcountRow[transferred]" is missing from JSON.');
        assert(json[r'transferred'] != null,
            'Required key "HeadcountRow[transferred]" has a null value in JSON.');
        return true;
      }());

      return HeadcountRow(
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        grade: LocalizedText.fromJson(json[r'grade']),
        sections: mapValueOfType<int>(json, r'sections')!,
        capacity: mapValueOfType<int>(json, r'capacity'),
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        male: mapValueOfType<int>(json, r'male')!,
        female: mapValueOfType<int>(json, r'female')!,
        saudi: mapValueOfType<int>(json, r'saudi')!,
        other: mapValueOfType<int>(json, r'other')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        withdrawn: mapValueOfType<int>(json, r'withdrawn')!,
        transferred: mapValueOfType<int>(json, r'transferred')!,
      );
    }
    return null;
  }

  static List<HeadcountRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HeadcountRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HeadcountRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HeadcountRow> mapFromJson(dynamic json) {
    final map = <String, HeadcountRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HeadcountRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HeadcountRow-objects as value to a dart map
  static Map<String, List<HeadcountRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HeadcountRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HeadcountRow.listFromJson(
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
    'sections',
    'capacity',
    'enrolled',
    'male',
    'female',
    'saudi',
    'other',
    'unplaced',
    'withdrawn',
    'transferred',
  };
}
