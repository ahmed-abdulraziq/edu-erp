//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Refundable {
  /// Returns a new [Refundable] instance.
  Refundable({
    required this.guardianId,
    required this.guardian,
    required this.currency,
    required this.credit,
    required this.tillCash,
    this.payments = const [],
  });

  String guardianId;

  LocalizedText guardian;

  String currency;

  double credit;

  double? tillCash;

  List<RefundablePayment> payments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Refundable &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          other.currency == currency &&
          other.credit == credit &&
          other.tillCash == tillCash &&
          _deepEquality.equals(other.payments, payments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (currency.hashCode) +
      (credit.hashCode) +
      (tillCash == null ? 0 : tillCash!.hashCode) +
      (payments.hashCode);

  @override
  String toString() =>
      'Refundable[guardianId=$guardianId, guardian=$guardian, currency=$currency, credit=$credit, tillCash=$tillCash, payments=$payments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'currency'] = this.currency;
    json[r'credit'] = this.credit;
    if (this.tillCash != null) {
      json[r'till_cash'] = this.tillCash;
    } else {
      json[r'till_cash'] = null;
    }
    json[r'payments'] = this.payments;
    return json;
  }

  /// Returns a new [Refundable] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Refundable? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "Refundable[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "Refundable[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "Refundable[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "Refundable[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "Refundable[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "Refundable[currency]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "Refundable[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "Refundable[credit]" has a null value in JSON.');
        assert(json.containsKey(r'till_cash'),
            'Required key "Refundable[till_cash]" is missing from JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "Refundable[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "Refundable[payments]" has a null value in JSON.');
        return true;
      }());

      return Refundable(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        currency: mapValueOfType<String>(json, r'currency')!,
        credit: mapValueOfType<double>(json, r'credit')!,
        tillCash: mapValueOfType<double>(json, r'till_cash'),
        payments: RefundablePayment.listFromJson(json[r'payments']),
      );
    }
    return null;
  }

  static List<Refundable> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Refundable>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Refundable.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Refundable> mapFromJson(dynamic json) {
    final map = <String, Refundable>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Refundable.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Refundable-objects as value to a dart map
  static Map<String, List<Refundable>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Refundable>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Refundable.listFromJson(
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
    'currency',
    'credit',
    'till_cash',
    'payments',
  };
}
