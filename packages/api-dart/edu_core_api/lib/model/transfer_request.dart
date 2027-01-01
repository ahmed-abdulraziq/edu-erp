//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TransferRequest {
  /// Returns a new [TransferRequest] instance.
  TransferRequest({
    required this.amount,
    required this.reference,
    required this.receivedOn,
    required this.note,
  });

  double amount;

  String? reference;

  DateTime receivedOn;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransferRequest &&
          other.amount == amount &&
          other.reference == reference &&
          other.receivedOn == receivedOn &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (amount.hashCode) +
      (reference == null ? 0 : reference!.hashCode) +
      (receivedOn.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'TransferRequest[amount=$amount, reference=$reference, receivedOn=$receivedOn, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'amount'] = this.amount;
    if (this.reference != null) {
      json[r'reference'] = this.reference;
    } else {
      json[r'reference'] = null;
    }
    json[r'received_on'] = _dateFormatter.format(this.receivedOn);
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [TransferRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TransferRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'amount'),
            'Required key "TransferRequest[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "TransferRequest[amount]" has a null value in JSON.');
        assert(json.containsKey(r'reference'),
            'Required key "TransferRequest[reference]" is missing from JSON.');
        assert(json.containsKey(r'received_on'),
            'Required key "TransferRequest[received_on]" is missing from JSON.');
        assert(json[r'received_on'] != null,
            'Required key "TransferRequest[received_on]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "TransferRequest[note]" is missing from JSON.');
        return true;
      }());

      return TransferRequest(
        amount: mapValueOfType<double>(json, r'amount')!,
        reference: mapValueOfType<String>(json, r'reference'),
        receivedOn: mapDateTime(json, r'received_on', r'')!,
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<TransferRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TransferRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TransferRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TransferRequest> mapFromJson(dynamic json) {
    final map = <String, TransferRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TransferRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TransferRequest-objects as value to a dart map
  static Map<String, List<TransferRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TransferRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TransferRequest.listFromJson(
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
    'received_on',
    'note',
  };
}
