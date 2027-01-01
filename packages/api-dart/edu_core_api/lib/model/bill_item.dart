//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class BillItem {
  /// Returns a new [BillItem] instance.
  BillItem({
    required this.id,
    required this.number,
    required this.reason,
    required this.issuedOn,
    required this.dueOn,
    required this.periodStart,
    required this.periodEnd,
    required this.net,
    required this.tax,
    required this.total,
    required this.paid,
    required this.credited,
    required this.outstanding,
    required this.refundable,
    required this.status,
    required this.clearance,
    required this.clearanceProblem,
    this.lines = const [],
    this.creditNotes = const [],
    this.payments = const [],
    required this.sadad,
  });

  String id;

  String number;

  String reason;

  DateTime issuedOn;

  DateTime dueOn;

  DateTime periodStart;

  DateTime periodEnd;

  double net;

  double tax;

  double total;

  double paid;

  double credited;

  double outstanding;

  double refundable;

  String status;

  String clearance;

  String? clearanceProblem;

  List<BillLineItem> lines;

  List<CreditNoteItem> creditNotes;

  List<PaymentItem> payments;

  SadadInfo? sadad;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is BillItem &&
          other.id == id &&
          other.number == number &&
          other.reason == reason &&
          other.issuedOn == issuedOn &&
          other.dueOn == dueOn &&
          other.periodStart == periodStart &&
          other.periodEnd == periodEnd &&
          other.net == net &&
          other.tax == tax &&
          other.total == total &&
          other.paid == paid &&
          other.credited == credited &&
          other.outstanding == outstanding &&
          other.refundable == refundable &&
          other.status == status &&
          other.clearance == clearance &&
          other.clearanceProblem == clearanceProblem &&
          _deepEquality.equals(other.lines, lines) &&
          _deepEquality.equals(other.creditNotes, creditNotes) &&
          _deepEquality.equals(other.payments, payments) &&
          other.sadad == sadad;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (reason.hashCode) +
      (issuedOn.hashCode) +
      (dueOn.hashCode) +
      (periodStart.hashCode) +
      (periodEnd.hashCode) +
      (net.hashCode) +
      (tax.hashCode) +
      (total.hashCode) +
      (paid.hashCode) +
      (credited.hashCode) +
      (outstanding.hashCode) +
      (refundable.hashCode) +
      (status.hashCode) +
      (clearance.hashCode) +
      (clearanceProblem == null ? 0 : clearanceProblem!.hashCode) +
      (lines.hashCode) +
      (creditNotes.hashCode) +
      (payments.hashCode) +
      (sadad == null ? 0 : sadad!.hashCode);

  @override
  String toString() =>
      'BillItem[id=$id, number=$number, reason=$reason, issuedOn=$issuedOn, dueOn=$dueOn, periodStart=$periodStart, periodEnd=$periodEnd, net=$net, tax=$tax, total=$total, paid=$paid, credited=$credited, outstanding=$outstanding, refundable=$refundable, status=$status, clearance=$clearance, clearanceProblem=$clearanceProblem, lines=$lines, creditNotes=$creditNotes, payments=$payments, sadad=$sadad]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'reason'] = this.reason;
    json[r'issued_on'] = _dateFormatter.format(this.issuedOn);
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'period_start'] = _dateFormatter.format(this.periodStart);
    json[r'period_end'] = _dateFormatter.format(this.periodEnd);
    json[r'net'] = this.net;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    json[r'paid'] = this.paid;
    json[r'credited'] = this.credited;
    json[r'outstanding'] = this.outstanding;
    json[r'refundable'] = this.refundable;
    json[r'status'] = this.status;
    json[r'clearance'] = this.clearance;
    if (this.clearanceProblem != null) {
      json[r'clearance_problem'] = this.clearanceProblem;
    } else {
      json[r'clearance_problem'] = null;
    }
    json[r'lines'] = this.lines;
    json[r'credit_notes'] = this.creditNotes;
    json[r'payments'] = this.payments;
    if (this.sadad != null) {
      json[r'sadad'] = this.sadad;
    } else {
      json[r'sadad'] = null;
    }
    return json;
  }

  /// Returns a new [BillItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static BillItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "BillItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "BillItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "BillItem[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "BillItem[number]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "BillItem[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "BillItem[reason]" has a null value in JSON.');
        assert(json.containsKey(r'issued_on'),
            'Required key "BillItem[issued_on]" is missing from JSON.');
        assert(json[r'issued_on'] != null,
            'Required key "BillItem[issued_on]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "BillItem[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "BillItem[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'period_start'),
            'Required key "BillItem[period_start]" is missing from JSON.');
        assert(json[r'period_start'] != null,
            'Required key "BillItem[period_start]" has a null value in JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "BillItem[period_end]" is missing from JSON.');
        assert(json[r'period_end'] != null,
            'Required key "BillItem[period_end]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "BillItem[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "BillItem[net]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "BillItem[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "BillItem[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "BillItem[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "BillItem[total]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "BillItem[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "BillItem[paid]" has a null value in JSON.');
        assert(json.containsKey(r'credited'),
            'Required key "BillItem[credited]" is missing from JSON.');
        assert(json[r'credited'] != null,
            'Required key "BillItem[credited]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "BillItem[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "BillItem[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'refundable'),
            'Required key "BillItem[refundable]" is missing from JSON.');
        assert(json[r'refundable'] != null,
            'Required key "BillItem[refundable]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "BillItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "BillItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'clearance'),
            'Required key "BillItem[clearance]" is missing from JSON.');
        assert(json[r'clearance'] != null,
            'Required key "BillItem[clearance]" has a null value in JSON.');
        assert(json.containsKey(r'clearance_problem'),
            'Required key "BillItem[clearance_problem]" is missing from JSON.');
        assert(json.containsKey(r'lines'),
            'Required key "BillItem[lines]" is missing from JSON.');
        assert(json[r'lines'] != null,
            'Required key "BillItem[lines]" has a null value in JSON.');
        assert(json.containsKey(r'credit_notes'),
            'Required key "BillItem[credit_notes]" is missing from JSON.');
        assert(json[r'credit_notes'] != null,
            'Required key "BillItem[credit_notes]" has a null value in JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "BillItem[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "BillItem[payments]" has a null value in JSON.');
        assert(json.containsKey(r'sadad'),
            'Required key "BillItem[sadad]" is missing from JSON.');
        return true;
      }());

      return BillItem(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        issuedOn: mapDateTime(json, r'issued_on', r'')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        periodStart: mapDateTime(json, r'period_start', r'')!,
        periodEnd: mapDateTime(json, r'period_end', r'')!,
        net: mapValueOfType<double>(json, r'net')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
        paid: mapValueOfType<double>(json, r'paid')!,
        credited: mapValueOfType<double>(json, r'credited')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        refundable: mapValueOfType<double>(json, r'refundable')!,
        status: mapValueOfType<String>(json, r'status')!,
        clearance: mapValueOfType<String>(json, r'clearance')!,
        clearanceProblem: mapValueOfType<String>(json, r'clearance_problem'),
        lines: BillLineItem.listFromJson(json[r'lines']),
        creditNotes: CreditNoteItem.listFromJson(json[r'credit_notes']),
        payments: PaymentItem.listFromJson(json[r'payments']),
        sadad: SadadInfo.fromJson(json[r'sadad']),
      );
    }
    return null;
  }

  static List<BillItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <BillItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = BillItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, BillItem> mapFromJson(dynamic json) {
    final map = <String, BillItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = BillItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of BillItem-objects as value to a dart map
  static Map<String, List<BillItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<BillItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = BillItem.listFromJson(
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
    'reason',
    'issued_on',
    'due_on',
    'period_start',
    'period_end',
    'net',
    'tax',
    'total',
    'paid',
    'credited',
    'outstanding',
    'refundable',
    'status',
    'clearance',
    'clearance_problem',
    'lines',
    'credit_notes',
    'payments',
    'sadad',
  };
}
