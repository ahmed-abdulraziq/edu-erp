//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class WithdrawRequest {
  /// Returns a new [WithdrawRequest] instance.
  WithdrawRequest({
    required this.effectiveDate,
    required this.reasonCode,
    required this.feePolicy,
    required this.note,
  });

  DateTime? effectiveDate;

  String? reasonCode;

  String? feePolicy;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is WithdrawRequest &&
          other.effectiveDate == effectiveDate &&
          other.reasonCode == reasonCode &&
          other.feePolicy == feePolicy &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (effectiveDate == null ? 0 : effectiveDate!.hashCode) +
      (reasonCode == null ? 0 : reasonCode!.hashCode) +
      (feePolicy == null ? 0 : feePolicy!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'WithdrawRequest[effectiveDate=$effectiveDate, reasonCode=$reasonCode, feePolicy=$feePolicy, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.effectiveDate != null) {
      json[r'effective_date'] = _dateFormatter.format(this.effectiveDate!);
    } else {
      json[r'effective_date'] = null;
    }
    if (this.reasonCode != null) {
      json[r'reason_code'] = this.reasonCode;
    } else {
      json[r'reason_code'] = null;
    }
    if (this.feePolicy != null) {
      json[r'fee_policy'] = this.feePolicy;
    } else {
      json[r'fee_policy'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [WithdrawRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static WithdrawRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'effective_date'),
            'Required key "WithdrawRequest[effective_date]" is missing from JSON.');
        assert(json.containsKey(r'reason_code'),
            'Required key "WithdrawRequest[reason_code]" is missing from JSON.');
        assert(json.containsKey(r'fee_policy'),
            'Required key "WithdrawRequest[fee_policy]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "WithdrawRequest[note]" is missing from JSON.');
        return true;
      }());

      return WithdrawRequest(
        effectiveDate: mapDateTime(json, r'effective_date', r''),
        reasonCode: mapValueOfType<String>(json, r'reason_code'),
        feePolicy: mapValueOfType<String>(json, r'fee_policy'),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<WithdrawRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <WithdrawRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = WithdrawRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, WithdrawRequest> mapFromJson(dynamic json) {
    final map = <String, WithdrawRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = WithdrawRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of WithdrawRequest-objects as value to a dart map
  static Map<String, List<WithdrawRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<WithdrawRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = WithdrawRequest.listFromJson(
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
    'reason_code',
    'fee_policy',
    'note',
  };
}
