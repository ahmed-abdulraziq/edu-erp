//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ArrearsReport {
  /// Returns a new [ArrearsReport] instance.
  ArrearsReport({
    required this.asOf,
    required this.currency,
    required this.guardians,
    required this.overdue,
    required this.aging,
    this.rows = const [],
  });

  DateTime asOf;

  String currency;

  int guardians;

  double overdue;

  ArrearsAging aging;

  List<ArrearsRow> rows;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ArrearsReport &&
          other.asOf == asOf &&
          other.currency == currency &&
          other.guardians == guardians &&
          other.overdue == overdue &&
          other.aging == aging &&
          _deepEquality.equals(other.rows, rows);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (asOf.hashCode) +
      (currency.hashCode) +
      (guardians.hashCode) +
      (overdue.hashCode) +
      (aging.hashCode) +
      (rows.hashCode);

  @override
  String toString() =>
      'ArrearsReport[asOf=$asOf, currency=$currency, guardians=$guardians, overdue=$overdue, aging=$aging, rows=$rows]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'as_of'] = _dateFormatter.format(this.asOf);
    json[r'currency'] = this.currency;
    json[r'guardians'] = this.guardians;
    json[r'overdue'] = this.overdue;
    json[r'aging'] = this.aging;
    json[r'rows'] = this.rows;
    return json;
  }

  /// Returns a new [ArrearsReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ArrearsReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'as_of'),
            'Required key "ArrearsReport[as_of]" is missing from JSON.');
        assert(json[r'as_of'] != null,
            'Required key "ArrearsReport[as_of]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "ArrearsReport[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "ArrearsReport[currency]" has a null value in JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "ArrearsReport[guardians]" is missing from JSON.');
        assert(json[r'guardians'] != null,
            'Required key "ArrearsReport[guardians]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "ArrearsReport[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "ArrearsReport[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'aging'),
            'Required key "ArrearsReport[aging]" is missing from JSON.');
        assert(json[r'aging'] != null,
            'Required key "ArrearsReport[aging]" has a null value in JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "ArrearsReport[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "ArrearsReport[rows]" has a null value in JSON.');
        return true;
      }());

      return ArrearsReport(
        asOf: mapDateTime(json, r'as_of', r'')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        guardians: mapValueOfType<int>(json, r'guardians')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        aging: ArrearsAging.fromJson(json[r'aging'])!,
        rows: ArrearsRow.listFromJson(json[r'rows']),
      );
    }
    return null;
  }

  static List<ArrearsReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ArrearsReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ArrearsReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ArrearsReport> mapFromJson(dynamic json) {
    final map = <String, ArrearsReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ArrearsReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ArrearsReport-objects as value to a dart map
  static Map<String, List<ArrearsReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ArrearsReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ArrearsReport.listFromJson(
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
    'currency',
    'guardians',
    'overdue',
    'aging',
    'rows',
  };
}
