//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AccountInvoice {
  /// Returns a new [AccountInvoice] instance.
  AccountInvoice({
    required this.id,
    required this.number,
    required this.installmentSeq,
    required this.isOpeningBalance,
    required this.isFinal,
    required this.dueOn,
    required this.students,
    required this.total,
    required this.credited,
    required this.paid,
    required this.outstanding,
  });

  String id;

  String number;

  int installmentSeq;

  bool isOpeningBalance;

  bool isFinal;

  DateTime dueOn;

  int students;

  double total;

  double credited;

  double paid;

  double outstanding;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountInvoice &&
          other.id == id &&
          other.number == number &&
          other.installmentSeq == installmentSeq &&
          other.isOpeningBalance == isOpeningBalance &&
          other.isFinal == isFinal &&
          other.dueOn == dueOn &&
          other.students == students &&
          other.total == total &&
          other.credited == credited &&
          other.paid == paid &&
          other.outstanding == outstanding;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (installmentSeq.hashCode) +
      (isOpeningBalance.hashCode) +
      (isFinal.hashCode) +
      (dueOn.hashCode) +
      (students.hashCode) +
      (total.hashCode) +
      (credited.hashCode) +
      (paid.hashCode) +
      (outstanding.hashCode);

  @override
  String toString() =>
      'AccountInvoice[id=$id, number=$number, installmentSeq=$installmentSeq, isOpeningBalance=$isOpeningBalance, isFinal=$isFinal, dueOn=$dueOn, students=$students, total=$total, credited=$credited, paid=$paid, outstanding=$outstanding]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'installment_seq'] = this.installmentSeq;
    json[r'is_opening_balance'] = this.isOpeningBalance;
    json[r'is_final'] = this.isFinal;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'students'] = this.students;
    json[r'total'] = this.total;
    json[r'credited'] = this.credited;
    json[r'paid'] = this.paid;
    json[r'outstanding'] = this.outstanding;
    return json;
  }

  /// Returns a new [AccountInvoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AccountInvoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "AccountInvoice[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "AccountInvoice[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "AccountInvoice[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "AccountInvoice[number]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "AccountInvoice[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "AccountInvoice[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'is_opening_balance'),
            'Required key "AccountInvoice[is_opening_balance]" is missing from JSON.');
        assert(json[r'is_opening_balance'] != null,
            'Required key "AccountInvoice[is_opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'is_final'),
            'Required key "AccountInvoice[is_final]" is missing from JSON.');
        assert(json[r'is_final'] != null,
            'Required key "AccountInvoice[is_final]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "AccountInvoice[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "AccountInvoice[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "AccountInvoice[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "AccountInvoice[students]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "AccountInvoice[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "AccountInvoice[total]" has a null value in JSON.');
        assert(json.containsKey(r'credited'),
            'Required key "AccountInvoice[credited]" is missing from JSON.');
        assert(json[r'credited'] != null,
            'Required key "AccountInvoice[credited]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "AccountInvoice[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "AccountInvoice[paid]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "AccountInvoice[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "AccountInvoice[outstanding]" has a null value in JSON.');
        return true;
      }());

      return AccountInvoice(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        isOpeningBalance: mapValueOfType<bool>(json, r'is_opening_balance')!,
        isFinal: mapValueOfType<bool>(json, r'is_final')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        students: mapValueOfType<int>(json, r'students')!,
        total: mapValueOfType<double>(json, r'total')!,
        credited: mapValueOfType<double>(json, r'credited')!,
        paid: mapValueOfType<double>(json, r'paid')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
      );
    }
    return null;
  }

  static List<AccountInvoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AccountInvoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AccountInvoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AccountInvoice> mapFromJson(dynamic json) {
    final map = <String, AccountInvoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AccountInvoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AccountInvoice-objects as value to a dart map
  static Map<String, List<AccountInvoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AccountInvoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AccountInvoice.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'number',
    'installment_seq',
    'is_opening_balance',
    'is_final',
    'due_on',
    'students',
    'total',
    'credited',
    'paid',
    'outstanding',
  };
}
