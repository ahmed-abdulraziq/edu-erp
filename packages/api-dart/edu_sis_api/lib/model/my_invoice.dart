//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyInvoice {
  /// Returns a new [MyInvoice] instance.
  MyInvoice({
    required this.id,
    required this.number,
    required this.installmentSeq,
    required this.isOpeningBalance,
    required this.isFinal,
    required this.issuedAt,
    required this.dueOn,
    required this.dueOnHijri,
    required this.total,
    required this.outstanding,
    this.students = const [],
  });

  String id;

  String number;

  int installmentSeq;

  bool isOpeningBalance;

  bool isFinal;

  DateTime issuedAt;

  DateTime dueOn;

  LocalizedText dueOnHijri;

  double total;

  double outstanding;

  List<LocalizedText> students;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyInvoice &&
          other.id == id &&
          other.number == number &&
          other.installmentSeq == installmentSeq &&
          other.isOpeningBalance == isOpeningBalance &&
          other.isFinal == isFinal &&
          other.issuedAt == issuedAt &&
          other.dueOn == dueOn &&
          other.dueOnHijri == dueOnHijri &&
          other.total == total &&
          other.outstanding == outstanding &&
          _deepEquality.equals(other.students, students);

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
      (dueOnHijri.hashCode) +
      (total.hashCode) +
      (outstanding.hashCode) +
      (students.hashCode);

  @override
  String toString() =>
      'MyInvoice[id=$id, number=$number, installmentSeq=$installmentSeq, isOpeningBalance=$isOpeningBalance, isFinal=$isFinal, issuedAt=$issuedAt, dueOn=$dueOn, dueOnHijri=$dueOnHijri, total=$total, outstanding=$outstanding, students=$students]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'installment_seq'] = this.installmentSeq;
    json[r'is_opening_balance'] = this.isOpeningBalance;
    json[r'is_final'] = this.isFinal;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'due_on_hijri'] = this.dueOnHijri;
    json[r'total'] = this.total;
    json[r'outstanding'] = this.outstanding;
    json[r'students'] = this.students;
    return json;
  }

  /// Returns a new [MyInvoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyInvoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "MyInvoice[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "MyInvoice[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "MyInvoice[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "MyInvoice[number]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "MyInvoice[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "MyInvoice[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'is_opening_balance'),
            'Required key "MyInvoice[is_opening_balance]" is missing from JSON.');
        assert(json[r'is_opening_balance'] != null,
            'Required key "MyInvoice[is_opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'is_final'),
            'Required key "MyInvoice[is_final]" is missing from JSON.');
        assert(json[r'is_final'] != null,
            'Required key "MyInvoice[is_final]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "MyInvoice[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "MyInvoice[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "MyInvoice[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "MyInvoice[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'due_on_hijri'),
            'Required key "MyInvoice[due_on_hijri]" is missing from JSON.');
        assert(json[r'due_on_hijri'] != null,
            'Required key "MyInvoice[due_on_hijri]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "MyInvoice[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "MyInvoice[total]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "MyInvoice[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "MyInvoice[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "MyInvoice[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "MyInvoice[students]" has a null value in JSON.');
        return true;
      }());

      return MyInvoice(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        isOpeningBalance: mapValueOfType<bool>(json, r'is_opening_balance')!,
        isFinal: mapValueOfType<bool>(json, r'is_final')!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        dueOnHijri: LocalizedText.fromJson(json[r'due_on_hijri'])!,
        total: mapValueOfType<double>(json, r'total')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        students: LocalizedText.listFromJson(json[r'students']),
      );
    }
    return null;
  }

  static List<MyInvoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyInvoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyInvoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyInvoice> mapFromJson(dynamic json) {
    final map = <String, MyInvoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyInvoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyInvoice-objects as value to a dart map
  static Map<String, List<MyInvoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyInvoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyInvoice.listFromJson(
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
    'due_on_hijri',
    'total',
    'outstanding',
    'students',
  };
}
