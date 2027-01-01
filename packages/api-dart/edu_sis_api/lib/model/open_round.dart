//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpenRound {
  /// Returns a new [OpenRound] instance.
  OpenRound({
    required this.academicYearId,
    required this.academicYear,
    required this.startsOn,
    required this.closesOn,
    this.grades = const [],
  });

  String academicYearId;

  String academicYear;

  DateTime startsOn;

  DateTime closesOn;

  List<OpenGrade> grades;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenRound &&
          other.academicYearId == academicYearId &&
          other.academicYear == academicYear &&
          other.startsOn == startsOn &&
          other.closesOn == closesOn &&
          _deepEquality.equals(other.grades, grades);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (academicYearId.hashCode) +
      (academicYear.hashCode) +
      (startsOn.hashCode) +
      (closesOn.hashCode) +
      (grades.hashCode);

  @override
  String toString() =>
      'OpenRound[academicYearId=$academicYearId, academicYear=$academicYear, startsOn=$startsOn, closesOn=$closesOn, grades=$grades]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'academic_year_id'] = this.academicYearId;
    json[r'academic_year'] = this.academicYear;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'closes_on'] = _dateFormatter.format(this.closesOn);
    json[r'grades'] = this.grades;
    return json;
  }

  /// Returns a new [OpenRound] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpenRound? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'academic_year_id'),
            'Required key "OpenRound[academic_year_id]" is missing from JSON.');
        assert(json[r'academic_year_id'] != null,
            'Required key "OpenRound[academic_year_id]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "OpenRound[academic_year]" is missing from JSON.');
        assert(json[r'academic_year'] != null,
            'Required key "OpenRound[academic_year]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "OpenRound[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "OpenRound[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'closes_on'),
            'Required key "OpenRound[closes_on]" is missing from JSON.');
        assert(json[r'closes_on'] != null,
            'Required key "OpenRound[closes_on]" has a null value in JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "OpenRound[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "OpenRound[grades]" has a null value in JSON.');
        return true;
      }());

      return OpenRound(
        academicYearId: mapValueOfType<String>(json, r'academic_year_id')!,
        academicYear: mapValueOfType<String>(json, r'academic_year')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        closesOn: mapDateTime(json, r'closes_on', r'')!,
        grades: OpenGrade.listFromJson(json[r'grades']),
      );
    }
    return null;
  }

  static List<OpenRound> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpenRound>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpenRound.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpenRound> mapFromJson(dynamic json) {
    final map = <String, OpenRound>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpenRound.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpenRound-objects as value to a dart map
  static Map<String, List<OpenRound>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpenRound>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpenRound.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'academic_year_id',
    'academic_year',
    'starts_on',
    'closes_on',
    'grades',
  };
}
