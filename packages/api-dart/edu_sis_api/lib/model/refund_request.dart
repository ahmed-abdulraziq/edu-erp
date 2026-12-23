//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RefundRequest {
  /// Returns a new [RefundRequest] instance.
  RefundRequest({
    required this.requestId,
    required this.amount,
    required this.refundedOn,
    required this.note,
  });

  String? requestId;

  double? amount;

  DateTime? refundedOn;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefundRequest &&
          other.requestId == requestId &&
          other.amount == amount &&
          other.refundedOn == refundedOn &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (requestId == null ? 0 : requestId!.hashCode) +
      (amount == null ? 0 : amount!.hashCode) +
      (refundedOn == null ? 0 : refundedOn!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'RefundRequest[requestId=$requestId, amount=$amount, refundedOn=$refundedOn, note=$note]';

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
    if (this.refundedOn != null) {
      json[r'refunded_on'] = _dateFormatter.format(this.refundedOn!);
    } else {
      json[r'refunded_on'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [RefundRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RefundRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'request_id'),
            'Required key "RefundRequest[request_id]" is missing from JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "RefundRequest[amount]" is missing from JSON.');
        assert(json.containsKey(r'refunded_on'),
            'Required key "RefundRequest[refunded_on]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "RefundRequest[note]" is missing from JSON.');
        return true;
      }());

      return RefundRequest(
        requestId: mapValueOfType<String>(json, r'request_id'),
        amount: mapValueOfType<double>(json, r'amount'),
        refundedOn: mapDateTime(json, r'refunded_on', r''),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<RefundRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RefundRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RefundRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RefundRequest> mapFromJson(dynamic json) {
    final map = <String, RefundRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RefundRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RefundRequest-objects as value to a dart map
  static Map<String, List<RefundRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RefundRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RefundRequest.listFromJson(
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
    'refunded_on',
    'note',
  };
}
