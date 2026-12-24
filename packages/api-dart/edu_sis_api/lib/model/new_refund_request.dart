//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NewRefundRequest {
  /// Returns a new [NewRefundRequest] instance.
  NewRefundRequest({
    required this.requestId,
    required this.amount,
    required this.way,
    required this.reason,
    required this.reference,
  });

  String? requestId;

  double? amount;

  String? way;

  String? reason;

  String? reference;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NewRefundRequest &&
          other.requestId == requestId &&
          other.amount == amount &&
          other.way == way &&
          other.reason == reason &&
          other.reference == reference;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (requestId == null ? 0 : requestId!.hashCode) +
      (amount == null ? 0 : amount!.hashCode) +
      (way == null ? 0 : way!.hashCode) +
      (reason == null ? 0 : reason!.hashCode) +
      (reference == null ? 0 : reference!.hashCode);

  @override
  String toString() =>
      'NewRefundRequest[requestId=$requestId, amount=$amount, way=$way, reason=$reason, reference=$reference]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.requestId != null) {
      json[r'request_id'] = this.requestId;
    } else {
      json[r'request_id'] = null;
    }
    if (this.amount != null) {
      json[r'amount'] = this.amount;
    } else {
      json[r'amount'] = null;
    }
    if (this.way != null) {
      json[r'way'] = this.way;
    } else {
      json[r'way'] = null;
    }
    if (this.reason != null) {
      json[r'reason'] = this.reason;
    } else {
      json[r'reason'] = null;
    }
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    return json;
  }

  /// Returns a new [NewRefundRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NewRefundRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'request_id'),
            'Required key "NewRefundRequest[request_id]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "NewRefundRequest[amount]" is missing from JSON.');
        assert(json.containsKey(r'way'),
            'Required key "NewRefundRequest[way]" is missing from JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "NewRefundRequest[reason]" is missing from JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "NewRefundRequest[reference]" is missing from JSON.');
        return true;
      }());

      return NewRefundRequest(
        requestId: mapValueOfType<String>(json, r'request_id'),
        amount: mapValueOfType<double>(json, r'amount'),
        way: mapValueOfType<String>(json, r'way'),
        reason: mapValueOfType<String>(json, r'reason'),
        reference: mapValueOfType<String>(json, r'reference'),
      );
    }
    return null;
  }

  static List<NewRefundRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NewRefundRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NewRefundRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NewRefundRequest> mapFromJson(dynamic json) {
    final map = <String, NewRefundRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NewRefundRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NewRefundRequest-objects as value to a dart map
  static Map<String, List<NewRefundRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NewRefundRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NewRefundRequest.listFromJson(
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
    'amount',
    'way',
    'reason',
    'reference',
  };
}
