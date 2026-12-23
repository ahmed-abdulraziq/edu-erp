//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StatementEntry {
  /// Returns a new [StatementEntry] instance.
  StatementEntry({
    required this.date,
    required this.kind,
    required this.number,
    required this.installmentSeq,
    required this.isOpeningBalance,
    required this.isFinal,
    required this.method,
    required this.charge,
    required this.paid,
    required this.balance,
  });

  DateTime date;

  String kind;

  String number;

  int installmentSeq;

  bool isOpeningBalance;

  bool isFinal;

  String? method;

  double charge;

  double paid;

  double balance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatementEntry &&
          other.date == date &&
          other.kind == kind &&
          other.number == number &&
          other.installmentSeq == installmentSeq &&
          other.isOpeningBalance == isOpeningBalance &&
          other.isFinal == isFinal &&
          other.method == method &&
          other.charge == charge &&
          other.paid == paid &&
          other.balance == balance;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (kind.hashCode) +
      (number.hashCode) +
      (installmentSeq.hashCode) +
      (isOpeningBalance.hashCode) +
      (isFinal.hashCode) +
      (method == null ? 0 : method!.hashCode) +
      (charge.hashCode) +
      (paid.hashCode) +
      (balance.hashCode);

  @override
  String toString() =>
      'StatementEntry[date=$date, kind=$kind, number=$number, installmentSeq=$installmentSeq, isOpeningBalance=$isOpeningBalance, isFinal=$isFinal, method=$method, charge=$charge, paid=$paid, balance=$balance]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date);
    json[r'kind'] = this.kind;
    json[r'number'] = this.number;
    json[r'installment_seq'] = this.installmentSeq;
    json[r'is_opening_balance'] = this.isOpeningBalance;
    json[r'is_final'] = this.isFinal;
    if (this.method != null) {
      json[r'method'] = this.method;
    } else {
      json[r'method'] = null;
    }
    json[r'charge'] = this.charge;
    json[r'paid'] = this.paid;
    json[r'balance'] = this.balance;
    return json;
  }

  /// Returns a new [StatementEntry] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StatementEntry? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'),
            'Required key "StatementEntry[date]" is missing from JSON.');
        assert(json[r'date'] != null,
            'Required key "StatementEntry[date]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "StatementEntry[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "StatementEntry[kind]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "StatementEntry[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "StatementEntry[number]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "StatementEntry[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "StatementEntry[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'is_opening_balance'),
            'Required key "StatementEntry[is_opening_balance]" is missing from JSON.');
        assert(json[r'is_opening_balance'] != null,
            'Required key "StatementEntry[is_opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'is_final'),
            'Required key "StatementEntry[is_final]" is missing from JSON.');
        assert(json[r'is_final'] != null,
            'Required key "StatementEntry[is_final]" has a null value in JSON.');
        assert(json.containsKey(r'method'),
            'Required key "StatementEntry[method]" is missing from JSON.');
        assert(json.containsKey(r'charge'),
            'Required key "StatementEntry[charge]" is missing from JSON.');
        assert(json[r'charge'] != null,
            'Required key "StatementEntry[charge]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "StatementEntry[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "StatementEntry[paid]" has a null value in JSON.');
        assert(json.containsKey(r'balance'),
            'Required key "StatementEntry[balance]" is missing from JSON.');
        assert(json[r'balance'] != null,
            'Required key "StatementEntry[balance]" has a null value in JSON.');
        return true;
      }());

      return StatementEntry(
        date: mapDateTime(json, r'date', r'')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        number: mapValueOfType<String>(json, r'number')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        isOpeningBalance: mapValueOfType<bool>(json, r'is_opening_balance')!,
        isFinal: mapValueOfType<bool>(json, r'is_final')!,
        method: mapValueOfType<String>(json, r'method'),
        charge: mapValueOfType<double>(json, r'charge')!,
        paid: mapValueOfType<double>(json, r'paid')!,
        balance: mapValueOfType<double>(json, r'balance')!,
      );
    }
    return null;
  }

  static List<StatementEntry> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StatementEntry>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StatementEntry.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StatementEntry> mapFromJson(dynamic json) {
    final map = <String, StatementEntry>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StatementEntry.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StatementEntry-objects as value to a dart map
  static Map<String, List<StatementEntry>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StatementEntry>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StatementEntry.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'kind',
    'number',
    'installment_seq',
    'is_opening_balance',
    'is_final',
    'method',
    'charge',
    'paid',
    'balance',
  };
}
