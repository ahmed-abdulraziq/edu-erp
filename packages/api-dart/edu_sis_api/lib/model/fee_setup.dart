//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeSetup {
  /// Returns a new [FeeSetup] instance.
  FeeSetup({
    required this.yearId,
    required this.yearCode,
    required this.yearStatus,
    required this.version,
    required this.status,
    required this.issuedInvoices,
    required this.currency,
    required this.options,
    this.items = const [],
    this.grades = const [],
    this.discountTypes = const [],
    this.plans = const [],
  });

  String yearId;

  String yearCode;

  String yearStatus;

  int version;

  String status;

  int issuedInvoices;

  String currency;

  FeeOptions options;

  List<FeeItem> items;

  List<GradeFees> grades;

  List<DiscountType> discountTypes;

  List<InstallmentPlan> plans;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeeSetup &&
          other.yearId == yearId &&
          other.yearCode == yearCode &&
          other.yearStatus == yearStatus &&
          other.version == version &&
          other.status == status &&
          other.issuedInvoices == issuedInvoices &&
          other.currency == currency &&
          other.options == options &&
          _deepEquality.equals(other.items, items) &&
          _deepEquality.equals(other.grades, grades) &&
          _deepEquality.equals(other.discountTypes, discountTypes) &&
          _deepEquality.equals(other.plans, plans);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (yearId.hashCode) +
      (yearCode.hashCode) +
      (yearStatus.hashCode) +
      (version.hashCode) +
      (status.hashCode) +
      (issuedInvoices.hashCode) +
      (currency.hashCode) +
      (options.hashCode) +
      (items.hashCode) +
      (grades.hashCode) +
      (discountTypes.hashCode) +
      (plans.hashCode);

  @override
  String toString() =>
      'FeeSetup[yearId=$yearId, yearCode=$yearCode, yearStatus=$yearStatus, version=$version, status=$status, issuedInvoices=$issuedInvoices, currency=$currency, options=$options, items=$items, grades=$grades, discountTypes=$discountTypes, plans=$plans]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'year_id'] = this.yearId;
    json[r'year_code'] = this.yearCode;
    json[r'year_status'] = this.yearStatus;
    json[r'version'] = this.version;
    json[r'status'] = this.status;
    json[r'issued_invoices'] = this.issuedInvoices;
    json[r'currency'] = this.currency;
    json[r'options'] = this.options;
    json[r'items'] = this.items;
    json[r'grades'] = this.grades;
    json[r'discount_types'] = this.discountTypes;
    json[r'plans'] = this.plans;
    return json;
  }

  /// Returns a new [FeeSetup] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeSetup? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'year_id'),
            'Required key "FeeSetup[year_id]" is missing from JSON.');
        assert(json[r'year_id'] != null,
            'Required key "FeeSetup[year_id]" has a null value in JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "FeeSetup[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "FeeSetup[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'year_status'),
            'Required key "FeeSetup[year_status]" is missing from JSON.');
        assert(json[r'year_status'] != null,
            'Required key "FeeSetup[year_status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "FeeSetup[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "FeeSetup[version]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "FeeSetup[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "FeeSetup[status]" has a null value in JSON.');
        assert(json.containsKey(r'issued_invoices'),
            'Required key "FeeSetup[issued_invoices]" is missing from JSON.');
        assert(json[r'issued_invoices'] != null,
            'Required key "FeeSetup[issued_invoices]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "FeeSetup[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "FeeSetup[currency]" has a null value in JSON.');
        assert(json.containsKey(r'options'),
            'Required key "FeeSetup[options]" is missing from JSON.');
        assert(json[r'options'] != null,
            'Required key "FeeSetup[options]" has a null value in JSON.');
        assert(json.containsKey(r'items'),
            'Required key "FeeSetup[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "FeeSetup[items]" has a null value in JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "FeeSetup[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "FeeSetup[grades]" has a null value in JSON.');
        assert(json.containsKey(r'discount_types'),
            'Required key "FeeSetup[discount_types]" is missing from JSON.');
        assert(json[r'discount_types'] != null,
            'Required key "FeeSetup[discount_types]" has a null value in JSON.');
        assert(json.containsKey(r'plans'),
            'Required key "FeeSetup[plans]" is missing from JSON.');
        assert(json[r'plans'] != null,
            'Required key "FeeSetup[plans]" has a null value in JSON.');
        return true;
      }());

      return FeeSetup(
        yearId: mapValueOfType<String>(json, r'year_id')!,
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        yearStatus: mapValueOfType<String>(json, r'year_status')!,
        version: mapValueOfType<int>(json, r'version')!,
        status: mapValueOfType<String>(json, r'status')!,
        issuedInvoices: mapValueOfType<int>(json, r'issued_invoices')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        options: FeeOptions.fromJson(json[r'options'])!,
        items: FeeItem.listFromJson(json[r'items']),
        grades: GradeFees.listFromJson(json[r'grades']),
        discountTypes: DiscountType.listFromJson(json[r'discount_types']),
        plans: InstallmentPlan.listFromJson(json[r'plans']),
      );
    }
    return null;
  }

  static List<FeeSetup> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FeeSetup>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeSetup.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeSetup> mapFromJson(dynamic json) {
    final map = <String, FeeSetup>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeSetup.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeSetup-objects as value to a dart map
  static Map<String, List<FeeSetup>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FeeSetup>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeSetup.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'year_id',
    'year_code',
    'year_status',
    'version',
    'status',
    'issued_invoices',
    'currency',
    'options',
    'items',
    'grades',
    'discount_types',
    'plans',
  };
}
