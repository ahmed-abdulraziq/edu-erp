//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreditLineRequest {
  /// Returns a new [CreditLineRequest] instance.
  CreditLineRequest({
    required this.invoiceLineId,
    required this.amount,
  });

  String invoiceLineId;

  double amount;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditLineRequest &&
          other.invoiceLineId == invoiceLineId &&
          other.amount == amount;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (invoiceLineId.hashCode) + (amount.hashCode);

  @override
  String toString() =>
      'CreditLineRequest[invoiceLineId=$invoiceLineId, amount=$amount]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'invoice_line_id'] = this.invoiceLineId;
    json[r'amount'] = this.amount;
    return json;
  }

  /// Returns a new [CreditLineRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreditLineRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'invoice_line_id'),
            'Required key "CreditLineRequest[invoice_line_id]" is missing from JSON.');
        assert(json[r'invoice_line_id'] != null,
            'Required key "CreditLineRequest[invoice_line_id]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "CreditLineRequest[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "CreditLineRequest[amount]" has a null value in JSON.');
        return true;
      }());

      return CreditLineRequest(
        invoiceLineId: mapValueOfType<String>(json, r'invoice_line_id')!,
        amount: mapValueOfType<double>(json, r'amount')!,
      );
    }
    return null;
  }

  static List<CreditLineRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreditLineRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreditLineRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreditLineRequest> mapFromJson(dynamic json) {
    final map = <String, CreditLineRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreditLineRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreditLineRequest-objects as value to a dart map
  static Map<String, List<CreditLineRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreditLineRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreditLineRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'invoice_line_id',
    'amount',
  };
}
