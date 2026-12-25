//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PayPage {
  /// Returns a new [PayPage] instance.
  PayPage({
    required this.school,
    required this.number,
    required this.installmentSeq,
    required this.isOpeningBalance,
    required this.isFinal,
    required this.dueOn,
    required this.dueOnHijri,
    this.students = const [],
    required this.currency,
    required this.total,
    required this.credited,
    required this.paid,
    required this.outstanding,
    required this.canPayOnline,
    required this.waiting,
    this.payments = const [],
    required this.canPaySadad,
    required this.sadad,
    required this.trial,
  });

  LocalizedText school;

  String number;

  int installmentSeq;

  bool isOpeningBalance;

  bool isFinal;

  DateTime dueOn;

  LocalizedText dueOnHijri;

  List<LocalizedText> students;

  String currency;

  double total;

  double credited;

  double paid;

  double outstanding;

  bool canPayOnline;

  bool waiting;

  List<InvoicePayment> payments;

  bool canPaySadad;

  SadadBill? sadad;

  bool trial;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PayPage &&
          other.school == school &&
          other.number == number &&
          other.installmentSeq == installmentSeq &&
          other.isOpeningBalance == isOpeningBalance &&
          other.isFinal == isFinal &&
          other.dueOn == dueOn &&
          other.dueOnHijri == dueOnHijri &&
          _deepEquality.equals(other.students, students) &&
          other.currency == currency &&
          other.total == total &&
          other.credited == credited &&
          other.paid == paid &&
          other.outstanding == outstanding &&
          other.canPayOnline == canPayOnline &&
          other.waiting == waiting &&
          _deepEquality.equals(other.payments, payments) &&
          other.canPaySadad == canPaySadad &&
          other.sadad == sadad &&
          other.trial == trial;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (school.hashCode) +
      (number.hashCode) +
      (installmentSeq.hashCode) +
      (isOpeningBalance.hashCode) +
      (isFinal.hashCode) +
      (dueOn.hashCode) +
      (dueOnHijri.hashCode) +
      (students.hashCode) +
      (currency.hashCode) +
      (total.hashCode) +
      (credited.hashCode) +
      (paid.hashCode) +
      (outstanding.hashCode) +
      (canPayOnline.hashCode) +
      (waiting.hashCode) +
      (payments.hashCode) +
      (canPaySadad.hashCode) +
      (sadad == null ? 0 : sadad!.hashCode) +
      (trial.hashCode);

  @override
  String toString() =>
      'PayPage[school=$school, number=$number, installmentSeq=$installmentSeq, isOpeningBalance=$isOpeningBalance, isFinal=$isFinal, dueOn=$dueOn, dueOnHijri=$dueOnHijri, students=$students, currency=$currency, total=$total, credited=$credited, paid=$paid, outstanding=$outstanding, canPayOnline=$canPayOnline, waiting=$waiting, payments=$payments, canPaySadad=$canPaySadad, sadad=$sadad, trial=$trial]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school'] = this.school;
    json[r'number'] = this.number;
    json[r'installment_seq'] = this.installmentSeq;
    json[r'is_opening_balance'] = this.isOpeningBalance;
    json[r'is_final'] = this.isFinal;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'due_on_hijri'] = this.dueOnHijri;
    json[r'students'] = this.students;
    json[r'currency'] = this.currency;
    json[r'total'] = this.total;
    json[r'credited'] = this.credited;
    json[r'paid'] = this.paid;
    json[r'outstanding'] = this.outstanding;
    json[r'can_pay_online'] = this.canPayOnline;
    json[r'waiting'] = this.waiting;
    json[r'payments'] = this.payments;
    json[r'can_pay_sadad'] = this.canPaySadad;
    if (this.sadad != null) {
      json[r'sadad'] = this.sadad;
    } else {
      json[r'sadad'] = null;
    }
    json[r'trial'] = this.trial;
    return json;
  }

  /// Returns a new [PayPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PayPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school'),
            'Required key "PayPage[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "PayPage[school]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "PayPage[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "PayPage[number]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "PayPage[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "PayPage[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'is_opening_balance'),
            'Required key "PayPage[is_opening_balance]" is missing from JSON.');
        assert(json[r'is_opening_balance'] != null,
            'Required key "PayPage[is_opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'is_final'),
            'Required key "PayPage[is_final]" is missing from JSON.');
        assert(json[r'is_final'] != null,
            'Required key "PayPage[is_final]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "PayPage[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "PayPage[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'due_on_hijri'),
            'Required key "PayPage[due_on_hijri]" is missing from JSON.');
        assert(json[r'due_on_hijri'] != null,
            'Required key "PayPage[due_on_hijri]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "PayPage[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "PayPage[students]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "PayPage[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "PayPage[currency]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "PayPage[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "PayPage[total]" has a null value in JSON.');
        assert(json.containsKey(r'credited'),
            'Required key "PayPage[credited]" is missing from JSON.');
        assert(json[r'credited'] != null,
            'Required key "PayPage[credited]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "PayPage[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "PayPage[paid]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "PayPage[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "PayPage[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'can_pay_online'),
            'Required key "PayPage[can_pay_online]" is missing from JSON.');
        assert(json[r'can_pay_online'] != null,
            'Required key "PayPage[can_pay_online]" has a null value in JSON.');
        assert(json.containsKey(r'waiting'),
            'Required key "PayPage[waiting]" is missing from JSON.');
        assert(json[r'waiting'] != null,
            'Required key "PayPage[waiting]" has a null value in JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "PayPage[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "PayPage[payments]" has a null value in JSON.');
        assert(json.containsKey(r'can_pay_sadad'),
            'Required key "PayPage[can_pay_sadad]" is missing from JSON.');
        assert(json[r'can_pay_sadad'] != null,
            'Required key "PayPage[can_pay_sadad]" has a null value in JSON.');
        assert(json.containsKey(r'sadad'),
            'Required key "PayPage[sadad]" is missing from JSON.');
        assert(json.containsKey(r'trial'),
            'Required key "PayPage[trial]" is missing from JSON.');
        assert(json[r'trial'] != null,
            'Required key "PayPage[trial]" has a null value in JSON.');
        return true;
      }());

      return PayPage(
        school: LocalizedText.fromJson(json[r'school'])!,
        number: mapValueOfType<String>(json, r'number')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        isOpeningBalance: mapValueOfType<bool>(json, r'is_opening_balance')!,
        isFinal: mapValueOfType<bool>(json, r'is_final')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        dueOnHijri: LocalizedText.fromJson(json[r'due_on_hijri'])!,
        students: LocalizedText.listFromJson(json[r'students']),
        currency: mapValueOfType<String>(json, r'currency')!,
        total: mapValueOfType<double>(json, r'total')!,
        credited: mapValueOfType<double>(json, r'credited')!,
        paid: mapValueOfType<double>(json, r'paid')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        canPayOnline: mapValueOfType<bool>(json, r'can_pay_online')!,
        waiting: mapValueOfType<bool>(json, r'waiting')!,
        payments: InvoicePayment.listFromJson(json[r'payments']),
        canPaySadad: mapValueOfType<bool>(json, r'can_pay_sadad')!,
        sadad: SadadBill.fromJson(json[r'sadad']),
        trial: mapValueOfType<bool>(json, r'trial')!,
      );
    }
    return null;
  }

  static List<PayPage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PayPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PayPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PayPage> mapFromJson(dynamic json) {
    final map = <String, PayPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PayPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PayPage-objects as value to a dart map
  static Map<String, List<PayPage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PayPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PayPage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school',
    'number',
    'installment_seq',
    'is_opening_balance',
    'is_final',
    'due_on',
    'due_on_hijri',
    'students',
    'currency',
    'total',
    'credited',
    'paid',
    'outstanding',
    'can_pay_online',
    'waiting',
    'payments',
    'can_pay_sadad',
    'sadad',
    'trial',
  };
}
