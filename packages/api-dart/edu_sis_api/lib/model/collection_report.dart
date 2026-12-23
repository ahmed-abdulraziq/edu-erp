//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CollectionReport {
  /// Returns a new [CollectionReport] instance.
  CollectionReport({
    required this.asOf,
    required this.currency,
    required this.year,
    required this.installment,
    this.installments = const [],
    this.rows = const [],
    required this.totals,
    required this.openingArrears,
    required this.openingGuardians,
  });

  DateTime asOf;

  String currency;

  String? year;

  String installment;

  List<InstallmentOption> installments;

  List<CollectionRow> rows;

  CollectionTotals totals;

  double openingArrears;

  int openingGuardians;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CollectionReport &&
          other.asOf == asOf &&
          other.currency == currency &&
          other.year == year &&
          other.installment == installment &&
          _deepEquality.equals(other.installments, installments) &&
          _deepEquality.equals(other.rows, rows) &&
          other.totals == totals &&
          other.openingArrears == openingArrears &&
          other.openingGuardians == openingGuardians;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (asOf.hashCode) +
      (currency.hashCode) +
      (year == null ? 0 : year!.hashCode) +
      (installment.hashCode) +
      (installments.hashCode) +
      (rows.hashCode) +
      (totals.hashCode) +
      (openingArrears.hashCode) +
      (openingGuardians.hashCode);

  @override
  String toString() =>
      'CollectionReport[asOf=$asOf, currency=$currency, year=$year, installment=$installment, installments=$installments, rows=$rows, totals=$totals, openingArrears=$openingArrears, openingGuardians=$openingGuardians]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'as_of'] = _dateFormatter.format(this.asOf);
    json[r'currency'] = this.currency;
    if (this.year != null) {
      json[r'year'] = this.year;
    } else {
      json[r'year'] = null;
    }
    json[r'installment'] = this.installment;
    json[r'installments'] = this.installments;
    json[r'rows'] = this.rows;
    json[r'totals'] = this.totals;
    json[r'opening_arrears'] = this.openingArrears;
    json[r'opening_guardians'] = this.openingGuardians;
    return json;
  }

  /// Returns a new [CollectionReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CollectionReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'as_of'),
            'Required key "CollectionReport[as_of]" is missing from JSON.');
        assert(json[r'as_of'] != null,
            'Required key "CollectionReport[as_of]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "CollectionReport[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "CollectionReport[currency]" has a null value in JSON.');
        assert(json.containsKey(r'year'),
            'Required key "CollectionReport[year]" is missing from JSON.');
        assert(json.containsKey(r'installment'),
            'Required key "CollectionReport[installment]" is missing from JSON.');
        assert(json[r'installment'] != null,
            'Required key "CollectionReport[installment]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "CollectionReport[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "CollectionReport[installments]" has a null value in JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "CollectionReport[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "CollectionReport[rows]" has a null value in JSON.');
        assert(json.containsKey(r'totals'),
            'Required key "CollectionReport[totals]" is missing from JSON.');
        assert(json[r'totals'] != null,
            'Required key "CollectionReport[totals]" has a null value in JSON.');
        assert(json.containsKey(r'opening_arrears'),
            'Required key "CollectionReport[opening_arrears]" is missing from JSON.');
        assert(json[r'opening_arrears'] != null,
            'Required key "CollectionReport[opening_arrears]" has a null value in JSON.');
        assert(json.containsKey(r'opening_guardians'),
            'Required key "CollectionReport[opening_guardians]" is missing from JSON.');
        assert(json[r'opening_guardians'] != null,
            'Required key "CollectionReport[opening_guardians]" has a null value in JSON.');
        return true;
      }());

      return CollectionReport(
        asOf: mapDateTime(json, r'as_of', r'')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        year: mapValueOfType<String>(json, r'year'),
        installment: mapValueOfType<String>(json, r'installment')!,
        installments: InstallmentOption.listFromJson(json[r'installments']),
        rows: CollectionRow.listFromJson(json[r'rows']),
        totals: CollectionTotals.fromJson(json[r'totals'])!,
        openingArrears: mapValueOfType<double>(json, r'opening_arrears')!,
        openingGuardians: mapValueOfType<int>(json, r'opening_guardians')!,
      );
    }
    return null;
  }

  static List<CollectionReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CollectionReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CollectionReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CollectionReport> mapFromJson(dynamic json) {
    final map = <String, CollectionReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CollectionReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CollectionReport-objects as value to a dart map
  static Map<String, List<CollectionReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CollectionReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CollectionReport.listFromJson(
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
    'year',
    'installment',
    'installments',
    'rows',
    'totals',
    'opening_arrears',
    'opening_guardians',
  };
}
