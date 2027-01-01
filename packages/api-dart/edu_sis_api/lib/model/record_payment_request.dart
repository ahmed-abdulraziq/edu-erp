//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordPaymentRequest {
  /// Returns a new [RecordPaymentRequest] instance.
  RecordPaymentRequest({
    required this.requestId,
    required this.guardianId,
    required this.amount,
    required this.method,
    required this.invoiceId,
    required this.reference,
  });

  String? requestId;

  String? guardianId;

  double? amount;

  String? method;

  String? invoiceId;

  String? reference;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordPaymentRequest &&
          other.requestId == requestId &&
          other.guardianId == guardianId &&
          other.amount == amount &&
          other.method == method &&
          other.invoiceId == invoiceId &&
          other.reference == reference;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (requestId == null ? 0 : requestId!.hashCode) +
      (guardianId == null ? 0 : guardianId!.hashCode) +
      (amount == null ? 0 : amount!.hashCode) +
      (method == null ? 0 : method!.hashCode) +
      (invoiceId == null ? 0 : invoiceId!.hashCode) +
      (reference == null ? 0 : reference!.hashCode);

  @override
  String toString() =>
      'RecordPaymentRequest[requestId=$requestId, guardianId=$guardianId, amount=$amount, method=$method, invoiceId=$invoiceId, reference=$reference]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.requestId != null) {
      json[r'request_id'] = this.requestId;
    } else {
      json[r'request_id'] = null;
    }
    if (this.guardianId != null) {
      json[r'guardian_id'] = this.guardianId;
    } else {
      json[r'guardian_id'] = null;
    }
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    if (this.method != null) {
      json[r'method'] = this.method;
    } else {
      json[r'method'] = null;
    }
    if (this.invoiceId != null) {
      json[r'invoice_id'] = this.invoiceId;
    } else {
      json[r'invoice_id'] = null;
    }
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    return json;
  }

  /// Returns a new [RecordPaymentRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordPaymentRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'request_id'),
            'Required key "RecordPaymentRequest[request_id]" is missing from JSON.');
        assert(json.containsKey(r'guardian_id'),
            'Required key "RecordPaymentRequest[guardian_id]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "RecordPaymentRequest[amount]" is missing from JSON.');
        assert(json.containsKey(r'method'),
            'Required key "RecordPaymentRequest[method]" is missing from JSON.');
        assert(json.containsKey(r'invoice_id'),
            'Required key "RecordPaymentRequest[invoice_id]" is missing from JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "RecordPaymentRequest[reference]" is missing from JSON.');
        return true;
      }());

      return RecordPaymentRequest(
        requestId: mapValueOfType<String>(json, r'request_id'),
        guardianId: mapValueOfType<String>(json, r'guardian_id'),
        amount: mapValueOfType<double>(json, r'amount'),
        method: mapValueOfType<String>(json, r'method'),
        invoiceId: mapValueOfType<String>(json, r'invoice_id'),
        reference: mapValueOfType<String>(json, r'reference'),
      );
    }
    return null;
  }

  static List<RecordPaymentRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecordPaymentRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordPaymentRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordPaymentRequest> mapFromJson(dynamic json) {
    final map = <String, RecordPaymentRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordPaymentRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordPaymentRequest-objects as value to a dart map
  static Map<String, List<RecordPaymentRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecordPaymentRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordPaymentRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'request_id',
    'guardian_id',
    'amount',
    'method',
    'invoice_id',
    'reference',
  };
}
