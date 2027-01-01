//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuardianStatement {
  /// Returns a new [GuardianStatement] instance.
  GuardianStatement({
    required this.guardianId,
    required this.guardian,
    this.students = const [],
    required this.currency,
    required this.from,
    required this.to,
    required this.openingBalance,
    required this.charged,
    required this.paid,
    required this.closingBalance,
    this.entries = const [],
  });

  String guardianId;

  LocalizedText guardian;

  List<LocalizedText> students;

  String currency;

  DateTime from;

  DateTime to;

  double openingBalance;

  double charged;

  double paid;

  double closingBalance;

  List<StatementEntry> entries;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuardianStatement &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          _deepEquality.equals(other.students, students) &&
          other.currency == currency &&
          other.from == from &&
          other.to == to &&
          other.openingBalance == openingBalance &&
          other.charged == charged &&
          other.paid == paid &&
          other.closingBalance == closingBalance &&
          _deepEquality.equals(other.entries, entries);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (currency.hashCode) +
      (from.hashCode) +
      (to.hashCode) +
      (openingBalance.hashCode) +
      (charged.hashCode) +
      (paid.hashCode) +
      (closingBalance.hashCode) +
      (entries.hashCode);

  @override
  String toString() =>
      'GuardianStatement[guardianId=$guardianId, guardian=$guardian, students=$students, currency=$currency, from=$from, to=$to, openingBalance=$openingBalance, charged=$charged, paid=$paid, closingBalance=$closingBalance, entries=$entries]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'currency'] = this.currency;
    json[r'from'] = _dateFormatter.format(this.from);
    json[r'to'] = _dateFormatter.format(this.to);
    json[r'opening_balance'] = this.openingBalance;
    json[r'charged'] = this.charged;
    json[r'paid'] = this.paid;
    json[r'closing_balance'] = this.closingBalance;
    json[r'entries'] = this.entries;
    return json;
  }

  /// Returns a new [GuardianStatement] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuardianStatement? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "GuardianStatement[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "GuardianStatement[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "GuardianStatement[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "GuardianStatement[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "GuardianStatement[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "GuardianStatement[students]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "GuardianStatement[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "GuardianStatement[currency]" has a null value in JSON.');
        assert(json.containsKey(r'from'),
            'Required key "GuardianStatement[from]" is missing from JSON.');
        assert(json[r'from'] != null,
            'Required key "GuardianStatement[from]" has a null value in JSON.');
        assert(json.containsKey(r'to'),
            'Required key "GuardianStatement[to]" is missing from JSON.');
        assert(json[r'to'] != null,
            'Required key "GuardianStatement[to]" has a null value in JSON.');
        assert(json.containsKey(r'opening_balance'),
            'Required key "GuardianStatement[opening_balance]" is missing from JSON.');
        assert(json[r'opening_balance'] != null,
            'Required key "GuardianStatement[opening_balance]" has a null value in JSON.');
        assert(json.containsKey(r'charged'),
            'Required key "GuardianStatement[charged]" is missing from JSON.');
        assert(json[r'charged'] != null,
            'Required key "GuardianStatement[charged]" has a null value in JSON.');
        assert(json.containsKey(r'paid'),
            'Required key "GuardianStatement[paid]" is missing from JSON.');
        assert(json[r'paid'] != null,
            'Required key "GuardianStatement[paid]" has a null value in JSON.');
        assert(json.containsKey(r'closing_balance'),
            'Required key "GuardianStatement[closing_balance]" is missing from JSON.');
        assert(json[r'closing_balance'] != null,
            'Required key "GuardianStatement[closing_balance]" has a null value in JSON.');
        assert(json.containsKey(r'entries'),
            'Required key "GuardianStatement[entries]" is missing from JSON.');
        assert(json[r'entries'] != null,
            'Required key "GuardianStatement[entries]" has a null value in JSON.');
        return true;
      }());

      return GuardianStatement(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: LocalizedText.listFromJson(json[r'students']),
        currency: mapValueOfType<String>(json, r'currency')!,
        from: mapDateTime(json, r'from', r'')!,
        to: mapDateTime(json, r'to', r'')!,
        openingBalance: mapValueOfType<double>(json, r'opening_balance')!,
        charged: mapValueOfType<double>(json, r'charged')!,
        paid: mapValueOfType<double>(json, r'paid')!,
        closingBalance: mapValueOfType<double>(json, r'closing_balance')!,
        entries: StatementEntry.listFromJson(json[r'entries']),
      );
    }
    return null;
  }

  static List<GuardianStatement> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuardianStatement>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuardianStatement.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuardianStatement> mapFromJson(dynamic json) {
    final map = <String, GuardianStatement>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuardianStatement.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuardianStatement-objects as value to a dart map
  static Map<String, List<GuardianStatement>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuardianStatement>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuardianStatement.listFromJson(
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
    'from',
    'to',
    'opening_balance',
    'charged',
    'paid',
    'closing_balance',
    'entries',
  };
}
