//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyInvoices {
  /// Returns a new [MyInvoices] instance.
  MyInvoices({
    required this.currency,
    required this.outstanding,
    required this.credit,
    required this.nextDueOn,
    required this.nextDueOnHijri,
    this.items = const [],
  });

  String? currency;

  double outstanding;

  double credit;

  DateTime? nextDueOn;

  LocalizedText? nextDueOnHijri;

  List<MyInvoice> items;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyInvoices &&
          other.currency == currency &&
          other.outstanding == outstanding &&
          other.credit == credit &&
          other.nextDueOn == nextDueOn &&
          other.nextDueOnHijri == nextDueOnHijri &&
          _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (currency == null ? 0 : currency!.hashCode) +
      (outstanding.hashCode) +
      (credit.hashCode) +
      (nextDueOn == null ? 0 : nextDueOn!.hashCode) +
      (nextDueOnHijri == null ? 0 : nextDueOnHijri!.hashCode) +
      (items.hashCode);

  @override
  String toString() =>
      'MyInvoices[currency=$currency, outstanding=$outstanding, credit=$credit, nextDueOn=$nextDueOn, nextDueOnHijri=$nextDueOnHijri, items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.currency != null) {
      json[r'currency'] = this.currency;
    } else {
      json[r'currency'] = null;
    }
    json[r'outstanding'] = this.outstanding;
    json[r'credit'] = this.credit;
    if (this.nextDueOn != null) {
      json[r'next_due_on'] = _dateFormatter.format(this.nextDueOn!);
    } else {
      json[r'next_due_on'] = null;
    }
    if (this.nextDueOnHijri != null) {
      json[r'next_due_on_hijri'] = this.nextDueOnHijri;
    } else {
      json[r'next_due_on_hijri'] = null;
    }
    json[r'items'] = this.items;
    return json;
  }

  /// Returns a new [MyInvoices] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyInvoices? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'currency'),
            'Required key "MyInvoices[currency]" is missing from JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "MyInvoices[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "MyInvoices[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "MyInvoices[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "MyInvoices[credit]" has a null value in JSON.');
        assert(json.containsKey(r'next_due_on'),
            'Required key "MyInvoices[next_due_on]" is missing from JSON.');
        assert(json.containsKey(r'next_due_on_hijri'),
            'Required key "MyInvoices[next_due_on_hijri]" is missing from JSON.');
        assert(json.containsKey(r'items'),
            'Required key "MyInvoices[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "MyInvoices[items]" has a null value in JSON.');
        return true;
      }());

      return MyInvoices(
        currency: mapValueOfType<String>(json, r'currency'),
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        credit: mapValueOfType<double>(json, r'credit')!,
        nextDueOn: mapDateTime(json, r'next_due_on', r''),
        nextDueOnHijri: LocalizedText.fromJson(json[r'next_due_on_hijri']),
        items: MyInvoice.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<MyInvoices> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyInvoices>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyInvoices.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyInvoices> mapFromJson(dynamic json) {
    final map = <String, MyInvoices>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyInvoices.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyInvoices-objects as value to a dart map
  static Map<String, List<MyInvoices>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyInvoices>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyInvoices.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'currency',
    'outstanding',
    'credit',
    'next_due_on',
    'next_due_on_hijri',
    'items',
  };
}
