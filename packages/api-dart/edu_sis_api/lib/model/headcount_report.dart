//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HeadcountReport {
  /// Returns a new [HeadcountReport] instance.
  HeadcountReport({
    required this.asOf,
    required this.year,
    this.rows = const [],
    required this.totals,
  });

  DateTime asOf;

  String? year;

  List<HeadcountRow> rows;

  HeadcountRow totals;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HeadcountReport &&
          other.asOf == asOf &&
          other.year == year &&
          _deepEquality.equals(other.rows, rows) &&
          other.totals == totals;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (asOf.hashCode) +
      (year == null ? 0 : year!.hashCode) +
      (rows.hashCode) +
      (totals.hashCode);

  @override
  String toString() =>
      'HeadcountReport[asOf=$asOf, year=$year, rows=$rows, totals=$totals]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'as_of'] = _dateFormatter.format(this.asOf);
    if (this.year != null) {
      json[r'year'] = this.year;
    } else {
      json[r'year'] = null;
    }
    json[r'rows'] = this.rows;
    json[r'totals'] = this.totals;
    return json;
  }

  /// Returns a new [HeadcountReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HeadcountReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'as_of'),
            'Required key "HeadcountReport[as_of]" is missing from JSON.');
        assert(json[r'as_of'] != null,
            'Required key "HeadcountReport[as_of]" has a null value in JSON.');
        assert(json.containsKey(r'year'),
            'Required key "HeadcountReport[year]" is missing from JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "HeadcountReport[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "HeadcountReport[rows]" has a null value in JSON.');
        assert(json.containsKey(r'totals'),
            'Required key "HeadcountReport[totals]" is missing from JSON.');
        assert(json[r'totals'] != null,
            'Required key "HeadcountReport[totals]" has a null value in JSON.');
        return true;
      }());

      return HeadcountReport(
        asOf: mapDateTime(json, r'as_of', r'')!,
        year: mapValueOfType<String>(json, r'year'),
        rows: HeadcountRow.listFromJson(json[r'rows']),
        totals: HeadcountRow.fromJson(json[r'totals'])!,
      );
    }
    return null;
  }

  static List<HeadcountReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HeadcountReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HeadcountReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HeadcountReport> mapFromJson(dynamic json) {
    final map = <String, HeadcountReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HeadcountReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HeadcountReport-objects as value to a dart map
  static Map<String, List<HeadcountReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HeadcountReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HeadcountReport.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'as_of',
    'year',
    'rows',
    'totals',
  };
}
