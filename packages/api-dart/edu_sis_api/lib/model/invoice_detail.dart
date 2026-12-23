//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvoiceDetail {
  /// Returns a new [InvoiceDetail] instance.
  InvoiceDetail({
    required this.id,
    required this.number,
    required this.yearCode,
    required this.installmentSeq,
    required this.isOpeningBalance,
    required this.isFinal,
    required this.issuedAt,
    required this.dueOn,
    required this.currency,
    required this.guardianId,
    required this.guardian,
    this.students = const [],
    this.lines = const [],
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.credited,
    required this.paid,
    required this.outstanding,
    required this.reporting,
    this.creditNotes = const [],
    this.payments = const [],
  });

  String id;

  String number;

  String yearCode;

  int installmentSeq;

  bool isOpeningBalance;

  bool isFinal;

  DateTime issuedAt;

  DateTime dueOn;

  String currency;

  String guardianId;

  LocalizedText guardian;

  List<InvoiceStudent> students;

  List<InvoiceLine> lines;

  double subtotal;

  double discount;

  double tax;

  double total;

  double credited;

  double paid;

  double outstanding;

  InvoiceReporting? reporting;

  List<CreditNoteItem> creditNotes;

  List<InvoicePayment> payments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceDetail &&
          other.id == id &&
          other.number == number &&
          other.yearCode == yearCode &&
          other.installmentSeq == installmentSeq &&
          other.isOpeningBalance == isOpeningBalance &&
          other.isFinal == isFinal &&
          other.issuedAt == issuedAt &&
          other.dueOn == dueOn &&
          other.currency == currency &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          _deepEquality.equals(other.students, students) &&
          _deepEquality.equals(other.lines, lines) &&
          other.subtotal == subtotal &&
          other.discount == discount &&
          other.tax == tax &&
          other.total == total &&
          other.credited == credited &&
          other.paid == paid &&
          other.outstanding == outstanding &&
          other.reporting == reporting &&
          _deepEquality.equals(other.creditNotes, creditNotes) &&
          _deepEquality.equals(other.payments, payments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (yearCode.hashCode) +
      (installmentSeq.hashCode) +
      (isOpeningBalance.hashCode) +
      (isFinal.hashCode) +
      (issuedAt.hashCode) +
      (dueOn.hashCode) +
      (currency.hashCode) +
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (lines.hashCode) +
      (subtotal.hashCode) +
      (discount.hashCode) +
      (tax.hashCode) +
      (total.hashCode) +
      (credited.hashCode) +
      (paid.hashCode) +
      (outstanding.hashCode) +
      (reporting == null ? 0 : reporting!.hashCode) +
      (creditNotes.hashCode) +
      (payments.hashCode);

  @override
  String toString() =>
      'InvoiceDetail[id=$id, number=$number, yearCode=$yearCode, installmentSeq=$installmentSeq, isOpeningBalance=$isOpeningBalance, isFinal=$isFinal, issuedAt=$issuedAt, dueOn=$dueOn, currency=$currency, guardianId=$guardianId, guardian=$guardian, students=$students, lines=$lines, subtotal=$subtotal, discount=$discount, tax=$tax, total=$total, credited=$credited, paid=$paid, outstanding=$outstanding, reporting=$reporting, creditNotes=$creditNotes, payments=$payments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'year_code'] = this.yearCode;
    json[r'installment_seq'] = this.installmentSeq;
    json[r'is_opening_balance'] = this.isOpeningBalance;
    json[r'is_final'] = this.isFinal;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'currency'] = this.currency;
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'lines'] = this.lines;
    json[r'subtotal'] = this.subtotal;
    json[r'discount'] = this.discount;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    json[r'credited'] = this.credited;
    json[r'paid'] = this.paid;
    json[r'outstanding'] = this.outstanding;
    if (this.reporting != null) {
      json[r'reporting'] = this.reporting;
    } else {
      json[r'reporting'] = null;
    }
    json[r'credit_notes'] = this.creditNotes;
    json[r'payments'] = this.payments;
    return json;
  }

  /// Returns a new [InvoiceDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvoiceDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "InvoiceDetail[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "InvoiceDetail[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "InvoiceDetail[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "InvoiceDetail[number]" has a null value in JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "InvoiceDetail[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "InvoiceDetail[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "InvoiceDetail[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "InvoiceDetail[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'is_opening_balance'),
            'Required key "InvoiceDetail[is_opening_balance]" is missing from JSON.');
        assert(json[r'is_opening_balance'] != null,
            'Required key "InvoiceDetail[is_opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'is_final'),
            'Required key "InvoiceDetail[is_final]" is missing from JSON.');
        assert(json[r'is_final'] != null,
            'Required key "InvoiceDetail[is_final]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "InvoiceDetail[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "InvoiceDetail[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "InvoiceDetail[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "InvoiceDetail[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "InvoiceDetail[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "InvoiceDetail[currency]" has a null value in JSON.');
        assert(json.containsKey(r'guardian_id'),
            'Required key "InvoiceDetail[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "InvoiceDetail[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "InvoiceDetail[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "InvoiceDetail[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "InvoiceDetail[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "InvoiceDetail[students]" has a null value in JSON.');
        assert(json.containsKey(r'lines'),
            'Required key "InvoiceDetail[lines]" is missing from JSON.');
        assert(json[r'lines'] != null,
            'Required key "InvoiceDetail[lines]" has a null value in JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "InvoiceDetail[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "InvoiceDetail[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "InvoiceDetail[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "InvoiceDetail[discount]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "InvoiceDetail[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "InvoiceDetail[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "InvoiceDetail[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "InvoiceDetail[total]" has a null value in JSON.');
        assert(json.containsKey(r'credited'),
            'Required key "InvoiceDetail[credited]" is missing from JSON.');
        assert(json[r'credited'] != null,
            'Required key "InvoiceDetail[credited]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "InvoiceDetail[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "InvoiceDetail[paid]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "InvoiceDetail[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "InvoiceDetail[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'reporting'),
            'Required key "InvoiceDetail[reporting]" is missing from JSON.');
        assert(json.containsKey(r'credit_notes'),
            'Required key "InvoiceDetail[credit_notes]" is missing from JSON.');
        assert(json[r'credit_notes'] != null,
            'Required key "InvoiceDetail[credit_notes]" has a null value in JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "InvoiceDetail[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "InvoiceDetail[payments]" has a null value in JSON.');
        return true;
      }());

      return InvoiceDetail(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        isOpeningBalance: mapValueOfType<bool>(json, r'is_opening_balance')!,
        isFinal: mapValueOfType<bool>(json, r'is_final')!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: InvoiceStudent.listFromJson(json[r'students']),
        lines: InvoiceLine.listFromJson(json[r'lines']),
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
        credited: mapValueOfType<double>(json, r'credited')!,
        paid: mapValueOfType<double>(json, r'paid')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        reporting: InvoiceReporting.fromJson(json[r'reporting']),
        creditNotes: CreditNoteItem.listFromJson(json[r'credit_notes']),
        payments: InvoicePayment.listFromJson(json[r'payments']),
      );
    }
    return null;
  }

  static List<InvoiceDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvoiceDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvoiceDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvoiceDetail> mapFromJson(dynamic json) {
    final map = <String, InvoiceDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvoiceDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvoiceDetail-objects as value to a dart map
  static Map<String, List<InvoiceDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvoiceDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvoiceDetail.listFromJson(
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
    'year_code',
    'installment_seq',
    'is_opening_balance',
    'is_final',
    'issued_at',
    'due_on',
    'currency',
    'guardian_id',
    'guardian',
    'students',
    'lines',
    'subtotal',
    'discount',
    'tax',
    'total',
    'credited',
    'paid',
    'outstanding',
    'reporting',
    'credit_notes',
    'payments',
  };
}
