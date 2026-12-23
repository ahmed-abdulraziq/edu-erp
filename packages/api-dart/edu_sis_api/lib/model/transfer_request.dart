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
    required this.effectiveDate,
    required this.destinationName,
    this.feePolicy,
  });

  DateTime? effectiveDate;

  String? destinationName;

  String? feePolicy;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TransferRequest &&
          other.effectiveDate == effectiveDate &&
          other.destinationName == destinationName &&
          other.feePolicy == feePolicy;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (effectiveDate == null ? 0 : effectiveDate!.hashCode) +
      (destinationName == null ? 0 : destinationName!.hashCode) +
      (feePolicy == null ? 0 : feePolicy!.hashCode);

  @override
  String toString() =>
      'TransferRequest[effectiveDate=$effectiveDate, destinationName=$destinationName, feePolicy=$feePolicy]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.effectiveDate != null) {
      json[r'effective_date'] = _dateFormatter.format(this.effectiveDate!);
    } else {
      json[r'effective_date'] = null;
    }
    if (this.destinationName != null) {
      json[r'destination_name'] = this.destinationName;
    } else {
      json[r'destination_name'] = null;
    }
    if (this.feePolicy != null) {
      json[r'fee_policy'] = this.feePolicy;
    } else {
      json[r'fee_policy'] = null;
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
        assert(json.containsKey(r'effective_date'),
            'Required key "TransferRequest[effective_date]" is missing from JSON.');
        assert(json.containsKey(r'destination_name'),
            'Required key "TransferRequest[destination_name]" is missing from JSON.');
        return true;
      }());

      return TransferRequest(
        effectiveDate: mapDateTime(json, r'effective_date', r''),
        destinationName: mapValueOfType<String>(json, r'destination_name'),
        feePolicy: mapValueOfType<String>(json, r'fee_policy'),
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
    'effective_date',
    'destination_name',
  };
}
