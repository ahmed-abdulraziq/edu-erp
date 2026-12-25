//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreditRequest {
  /// Returns a new [CreditRequest] instance.
  CreditRequest({
    required this.amount,
    required this.reason,
    required this.reasonEn,
  });

  double? amount;

  String? reason;

  String? reasonEn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditRequest &&
          other.amount == amount &&
          other.reason == reason &&
          other.reasonEn == reasonEn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (amount == null ? 0 : amount!.hashCode) +
      (reason == null ? 0 : reason!.hashCode) +
      (reasonEn == null ? 0 : reasonEn!.hashCode);

  @override
  String toString() =>
      'CreditRequest[amount=$amount, reason=$reason, reasonEn=$reasonEn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    if (this.reasonEn != null) {
      json[r'reason_en'] = this.reasonEn;
    } else {
      json[r'reason_en'] = null;
    }
    return json;
  }

  /// Returns a new [CreditRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreditRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'amount'),
            'Required key "CreditRequest[amount]" is missing from JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "CreditRequest[reason]" is missing from JSON.');
        assert(json.containsKey(r'reason_en'),
            'Required key "CreditRequest[reason_en]" is missing from JSON.');
        return true;
      }());

      return CreditRequest(
        amount: mapValueOfType<double>(json, r'amount'),
        reason: mapValueOfType<String>(json, r'reason'),
        reasonEn: mapValueOfType<String>(json, r'reason_en'),
      );
    }
    return null;
  }

  static List<CreditRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreditRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreditRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreditRequest> mapFromJson(dynamic json) {
    final map = <String, CreditRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreditRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreditRequest-objects as value to a dart map
  static Map<String, List<CreditRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreditRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreditRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'amount',
    'reason',
    'reason_en',
  };
}
