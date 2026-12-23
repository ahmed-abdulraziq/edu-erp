//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvoiceListItem {
  /// Returns a new [InvoiceListItem] instance.
  InvoiceListItem({
    required this.id,
    required this.number,
    required this.installmentSeq,
    required this.isOpeningBalance,
    required this.isFinal,
    required this.issuedAt,
    required this.dueOn,
    required this.guardian,
    this.students = const [],
    required this.total,
    required this.credited,
    required this.outstanding,
    required this.reportingStatus,
  });

  String id;

  String number;

  int installmentSeq;

  bool isOpeningBalance;

  bool isFinal;

  DateTime issuedAt;

  DateTime dueOn;

  LocalizedText guardian;

  List<LocalizedText> students;

  double total;

  double credited;

  double outstanding;

  String? reportingStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceListItem &&
          other.id == id &&
          other.number == number &&
          other.installmentSeq == installmentSeq &&
          other.isOpeningBalance == isOpeningBalance &&
          other.isFinal == isFinal &&
          other.issuedAt == issuedAt &&
          other.dueOn == dueOn &&
          other.guardian == guardian &&
          _deepEquality.equals(other.students, students) &&
          other.total == total &&
          other.credited == credited &&
          other.outstanding == outstanding &&
          other.reportingStatus == reportingStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (installmentSeq.hashCode) +
      (isOpeningBalance.hashCode) +
      (isFinal.hashCode) +
      (issuedAt.hashCode) +
      (dueOn.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (total.hashCode) +
      (credited.hashCode) +
      (outstanding.hashCode) +
      (reportingStatus == null ? 0 : reportingStatus!.hashCode);

  @override
  String toString() =>
      'InvoiceListItem[id=$id, number=$number, installmentSeq=$installmentSeq, isOpeningBalance=$isOpeningBalance, isFinal=$isFinal, issuedAt=$issuedAt, dueOn=$dueOn, guardian=$guardian, students=$students, total=$total, credited=$credited, outstanding=$outstanding, reportingStatus=$reportingStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'installment_seq'] = this.installmentSeq;
    json[r'is_opening_balance'] = this.isOpeningBalance;
    json[r'is_final'] = this.isFinal;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'total'] = this.total;
    json[r'credited'] = this.credited;
    json[r'outstanding'] = this.outstanding;
    if (this.reportingStatus != null) {
      json[r'reporting_status'] = this.reportingStatus;
    } else {
      json[r'reporting_status'] = null;
    }
    return json;
  }

  /// Returns a new [InvoiceListItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvoiceListItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "InvoiceListItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "InvoiceListItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "InvoiceListItem[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "InvoiceListItem[number]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "InvoiceListItem[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "InvoiceListItem[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'is_opening_balance'),
            'Required key "InvoiceListItem[is_opening_balance]" is missing from JSON.');
        assert(json[r'is_opening_balance'] != null,
            'Required key "InvoiceListItem[is_opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'is_final'),
            'Required key "InvoiceListItem[is_final]" is missing from JSON.');
        assert(json[r'is_final'] != null,
            'Required key "InvoiceListItem[is_final]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "InvoiceListItem[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "InvoiceListItem[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "InvoiceListItem[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "InvoiceListItem[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "InvoiceListItem[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "InvoiceListItem[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "InvoiceListItem[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "InvoiceListItem[students]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "InvoiceListItem[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "InvoiceListItem[total]" has a null value in JSON.');
        assert(json.containsKey(r'credited'),
            'Required key "InvoiceListItem[credited]" is missing from JSON.');
        assert(json[r'credited'] != null,
            'Required key "InvoiceListItem[credited]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "InvoiceListItem[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "InvoiceListItem[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'reporting_status'),
            'Required key "InvoiceListItem[reporting_status]" is missing from JSON.');
        return true;
      }());

      return InvoiceListItem(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        isOpeningBalance: mapValueOfType<bool>(json, r'is_opening_balance')!,
        isFinal: mapValueOfType<bool>(json, r'is_final')!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: LocalizedText.listFromJson(json[r'students']),
        total: mapValueOfType<double>(json, r'total')!,
        credited: mapValueOfType<double>(json, r'credited')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        reportingStatus: mapValueOfType<String>(json, r'reporting_status'),
      );
    }
    return null;
  }

  static List<InvoiceListItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvoiceListItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvoiceListItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvoiceListItem> mapFromJson(dynamic json) {
    final map = <String, InvoiceListItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvoiceListItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvoiceListItem-objects as value to a dart map
  static Map<String, List<InvoiceListItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvoiceListItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvoiceListItem.listFromJson(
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
    'issued_at',
    'due_on',
    'guardian',
    'students',
    'total',
    'credited',
    'outstanding',
    'reporting_status',
  };
}
