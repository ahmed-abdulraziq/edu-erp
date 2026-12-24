//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RecordFoundRequest {
  /// Returns a new [RecordFoundRequest] instance.
  RecordFoundRequest({
    required this.guardianId,
    required this.invoiceId,
  });

  String? guardianId;

  String? invoiceId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RecordFoundRequest &&
          other.guardianId == guardianId &&
          other.invoiceId == invoiceId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId == null ? 0 : guardianId!.hashCode) +
      (invoiceId == null ? 0 : invoiceId!.hashCode);

  @override
  String toString() =>
      'RecordFoundRequest[guardianId=$guardianId, invoiceId=$invoiceId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.guardianId != null) {
      json[r'guardian_id'] = this.guardianId;
    } else {
      json[r'guardian_id'] = null;
    }
    if (this.invoiceId != null) {
      json[r'invoice_id'] = this.invoiceId;
    } else {
      json[r'invoice_id'] = null;
    }
    return json;
  }

  /// Returns a new [RecordFoundRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RecordFoundRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "RecordFoundRequest[guardian_id]" is missing from JSON.');
        assert(json.containsKey(r'invoice_id'),
            'Required key "RecordFoundRequest[invoice_id]" is missing from JSON.');
        return true;
      }());

      return RecordFoundRequest(
        guardianId: mapValueOfType<String>(json, r'guardian_id'),
        invoiceId: mapValueOfType<String>(json, r'invoice_id'),
      );
    }
    return null;
  }

  static List<RecordFoundRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RecordFoundRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RecordFoundRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RecordFoundRequest> mapFromJson(dynamic json) {
    final map = <String, RecordFoundRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RecordFoundRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RecordFoundRequest-objects as value to a dart map
  static Map<String, List<RecordFoundRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RecordFoundRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RecordFoundRequest.listFromJson(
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
    'invoice_id',
  };
}
