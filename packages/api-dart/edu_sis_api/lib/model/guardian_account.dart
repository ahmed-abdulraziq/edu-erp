//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianAccount {
  /// Returns a new [GuardianAccount] instance.
  GuardianAccount({
    required this.guardianId,
    required this.guardian,
    this.students = const [],
    required this.currency,
    required this.outstanding,
    required this.overdue,
    required this.credit,
    this.invoices = const [],
    required this.next,
    this.payments = const [],
  });

  String guardianId;

  LocalizedText guardian;

  List<AccountStudent> students;

  String currency;

  double outstanding;

  double overdue;

  double credit;

  List<AccountInvoice> invoices;

  NextInstallment? next;

  List<PaymentItem> payments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardianAccount &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          _deepEquality.equals(other.students, students) &&
          other.currency == currency &&
          other.outstanding == outstanding &&
          other.overdue == overdue &&
          other.credit == credit &&
          _deepEquality.equals(other.invoices, invoices) &&
          other.next == next &&
          _deepEquality.equals(other.payments, payments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (currency.hashCode) +
      (outstanding.hashCode) +
      (overdue.hashCode) +
      (credit.hashCode) +
      (invoices.hashCode) +
      (next == null ? 0 : next!.hashCode) +
      (payments.hashCode);

  @override
  String toString() =>
      'GuardianAccount[guardianId=$guardianId, guardian=$guardian, students=$students, currency=$currency, outstanding=$outstanding, overdue=$overdue, credit=$credit, invoices=$invoices, next=$next, payments=$payments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'currency'] = this.currency;
    json[r'outstanding'] = this.outstanding;
    json[r'overdue'] = this.overdue;
    json[r'credit'] = this.credit;
    json[r'invoices'] = this.invoices;
    if (this.next != null) {
      json[r'next'] = this.next;
    } else {
      json[r'next'] = null;
    }
    json[r'payments'] = this.payments;
    return json;
  }

  /// Returns a new [GuardianAccount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardianAccount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "GuardianAccount[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "GuardianAccount[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "GuardianAccount[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "GuardianAccount[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "GuardianAccount[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "GuardianAccount[students]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "GuardianAccount[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "GuardianAccount[currency]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "GuardianAccount[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "GuardianAccount[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "GuardianAccount[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "GuardianAccount[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "GuardianAccount[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "GuardianAccount[credit]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "GuardianAccount[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "GuardianAccount[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'next'),
            'Required key "GuardianAccount[next]" is missing from JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "GuardianAccount[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "GuardianAccount[payments]" has a null value in JSON.');
        return true;
      }());

      return GuardianAccount(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: AccountStudent.listFromJson(json[r'students']),
        currency: mapValueOfType<String>(json, r'currency')!,
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        overdue: mapValueOfType<double>(json, r'overdue')!,
        credit: mapValueOfType<double>(json, r'credit')!,
        invoices: AccountInvoice.listFromJson(json[r'invoices']),
        next: NextInstallment.fromJson(json[r'next']),
        payments: PaymentItem.listFromJson(json[r'payments']),
      );
    }
    return null;
  }

  static List<GuardianAccount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardianAccount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardianAccount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardianAccount> mapFromJson(dynamic json) {
    final map = <String, GuardianAccount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardianAccount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardianAccount-objects as value to a dart map
  static Map<String, List<GuardianAccount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardianAccount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardianAccount.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'guardian_id',
    'guardian',
    'students',
    'currency',
    'outstanding',
    'overdue',
    'credit',
    'invoices',
    'next',
    'payments',
  };
}
