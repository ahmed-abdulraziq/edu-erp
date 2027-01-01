//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RefundTransferRequest {
  /// Returns a new [RefundTransferRequest] instance.
  RefundTransferRequest({
    required this.amount,
    required this.reference,
    required this.transferredOn,
  });

  double amount;

  String? reference;

  DateTime transferredOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefundTransferRequest &&
          other.amount == amount &&
          other.reference == reference &&
          other.transferredOn == transferredOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (amount.hashCode) +
      (reference == null ? 0 : reference!.hashCode) +
      (transferredOn.hashCode);

  @override
  String toString() =>
      'RefundTransferRequest[amount=$amount, reference=$reference, transferredOn=$transferredOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'amount'] = this.amount;
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    json[r'transferred_on'] = _dateFormatter.format(this.transferredOn);
    return json;
  }

  /// Returns a new [RefundTransferRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RefundTransferRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'amount'),
            'Required key "RefundTransferRequest[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "RefundTransferRequest[amount]" has a null value in JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "RefundTransferRequest[reference]" is missing from JSON.');
        assert(json.containsKey(r'transferred_on'),
            'Required key "RefundTransferRequest[transferred_on]" is missing from JSON.');
        assert(json[r'transferred_on'] != null,
            'Required key "RefundTransferRequest[transferred_on]" has a null value in JSON.');
        return true;
      }());

      return RefundTransferRequest(
        amount: mapValueOfType<double>(json, r'amount')!,
        reference: mapValueOfType<String>(json, r'reference'),
        transferredOn: mapDateTime(json, r'transferred_on', r'')!,
      );
    }
    return null;
  }

  static List<RefundTransferRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RefundTransferRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RefundTransferRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RefundTransferRequest> mapFromJson(dynamic json) {
    final map = <String, RefundTransferRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RefundTransferRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RefundTransferRequest-objects as value to a dart map
  static Map<String, List<RefundTransferRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RefundTransferRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RefundTransferRequest.listFromJson(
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
    'reference',
    'transferred_on',
  };
}
