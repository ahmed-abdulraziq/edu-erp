//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverPreview {
  /// Returns a new [RolloverPreview] instance.
  RolloverPreview({
    required this.fromYear,
    required this.toYear,
    this.blockers = const [],
    required this.approvableFrom,
    required this.counts,
    required this.placed,
    required this.unplaced,
    this.grades = const [],
    this.nextYear = const [],
  });

  RolloverYear fromYear;

  RolloverYear toYear;

  List<String> blockers;

  DateTime approvableFrom;

  RolloverCounts counts;

  int placed;

  int unplaced;

  List<RolloverGrade> grades;

  List<RolloverTarget> nextYear;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverPreview &&
          other.fromYear == fromYear &&
          other.toYear == toYear &&
          _deepEquality.equals(other.blockers, blockers) &&
          other.approvableFrom == approvableFrom &&
          other.counts == counts &&
          other.placed == placed &&
          other.unplaced == unplaced &&
          _deepEquality.equals(other.grades, grades) &&
          _deepEquality.equals(other.nextYear, nextYear);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (fromYear.hashCode) +
      (toYear.hashCode) +
      (blockers.hashCode) +
      (approvableFrom.hashCode) +
      (counts.hashCode) +
      (placed.hashCode) +
      (unplaced.hashCode) +
      (grades.hashCode) +
      (nextYear.hashCode);

  @override
  String toString() =>
      'RolloverPreview[fromYear=$fromYear, toYear=$toYear, blockers=$blockers, approvableFrom=$approvableFrom, counts=$counts, placed=$placed, unplaced=$unplaced, grades=$grades, nextYear=$nextYear]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'from_year'] = this.fromYear;
    json[r'to_year'] = this.toYear;
    json[r'blockers'] = this.blockers;
    json[r'approvable_from'] = _dateFormatter.format(this.approvableFrom);
    json[r'counts'] = this.counts;
    json[r'placed'] = this.placed;
    json[r'unplaced'] = this.unplaced;
    json[r'grades'] = this.grades;
    json[r'next_year'] = this.nextYear;
    return json;
  }

  /// Returns a new [RolloverPreview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverPreview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from_year'),
            'Required key "RolloverPreview[from_year]" is missing from JSON.');
        assert(json[r'from_year'] != null,
            'Required key "RolloverPreview[from_year]" has a null value in JSON.');
        assert(json.containsKey(r'to_year'),
            'Required key "RolloverPreview[to_year]" is missing from JSON.');
        assert(json[r'to_year'] != null,
            'Required key "RolloverPreview[to_year]" has a null value in JSON.');
        assert(json.containsKey(r'blockers'),
            'Required key "RolloverPreview[blockers]" is missing from JSON.');
        assert(json[r'blockers'] != null,
            'Required key "RolloverPreview[blockers]" has a null value in JSON.');
        assert(json.containsKey(r'approvable_from'),
            'Required key "RolloverPreview[approvable_from]" is missing from JSON.');
        assert(json[r'approvable_from'] != null,
            'Required key "RolloverPreview[approvable_from]" has a null value in JSON.');
        assert(json.containsKey(r'counts'),
            'Required key "RolloverPreview[counts]" is missing from JSON.');
        assert(json[r'counts'] != null,
            'Required key "RolloverPreview[counts]" has a null value in JSON.');
        assert(json.containsKey(r'placed'),
            'Required key "RolloverPreview[placed]" is missing from JSON.');
        assert(json[r'placed'] != null,
            'Required key "RolloverPreview[placed]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "RolloverPreview[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "RolloverPreview[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "RolloverPreview[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "RolloverPreview[grades]" has a null value in JSON.');
        assert(json.containsKey(r'next_year'),
            'Required key "RolloverPreview[next_year]" is missing from JSON.');
        assert(json[r'next_year'] != null,
            'Required key "RolloverPreview[next_year]" has a null value in JSON.');
        return true;
      }());

      return RolloverPreview(
        fromYear: RolloverYear.fromJson(json[r'from_year'])!,
        toYear: RolloverYear.fromJson(json[r'to_year'])!,
        blockers: json[r'blockers'] is Iterable
            ? (json[r'blockers'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        approvableFrom: mapDateTime(json, r'approvable_from', r'')!,
        counts: RolloverCounts.fromJson(json[r'counts'])!,
        placed: mapValueOfType<int>(json, r'placed')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        grades: RolloverGrade.listFromJson(json[r'grades']),
        nextYear: RolloverTarget.listFromJson(json[r'next_year']),
      );
    }
    return null;
  }

  static List<RolloverPreview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverPreview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverPreview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverPreview> mapFromJson(dynamic json) {
    final map = <String, RolloverPreview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverPreview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverPreview-objects as value to a dart map
  static Map<String, List<RolloverPreview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverPreview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverPreview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from_year',
    'to_year',
    'blockers',
    'approvable_from',
    'counts',
    'placed',
    'unplaced',
    'grades',
    'next_year',
  };
}
