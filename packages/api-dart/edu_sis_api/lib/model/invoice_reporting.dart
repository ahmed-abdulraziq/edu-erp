//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InvoiceReporting {
  /// Returns a new [InvoiceReporting] instance.
  InvoiceReporting({
    required this.status,
    required this.counter,
    required this.uuid,
    required this.submittedAt,
    required this.error,
  });

  String status;

  int counter;

  String uuid;

  DateTime? submittedAt;

  String? error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InvoiceReporting &&
          other.status == status &&
          other.counter == counter &&
          other.uuid == uuid &&
          other.submittedAt == submittedAt &&
          other.error == error;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (status.hashCode) +
      (counter.hashCode) +
      (uuid.hashCode) +
      (submittedAt == null ? 0 : submittedAt!.hashCode) +
      (error == null ? 0 : error!.hashCode);

  @override
  String toString() =>
      'InvoiceReporting[status=$status, counter=$counter, uuid=$uuid, submittedAt=$submittedAt, error=$error]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'status'] = this.status;
    json[r'counter'] = this.counter;
    json[r'uuid'] = this.uuid;
    if (this.submittedAt != null) {
      json[r'submitted_at'] = this.submittedAt!.toUtc().toIso8601String();
    } else {
      json[r'submitted_at'] = null;
    }
    if (this.error != null) {
      json[r'error'] = this.error;
    } else {
      json[r'error'] = null;
    }
    return json;
  }

  /// Returns a new [InvoiceReporting] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InvoiceReporting? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'status'),
            'Required key "InvoiceReporting[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "InvoiceReporting[status]" has a null value in JSON.');
        assert(json.containsKey(r'counter'),
            'Required key "InvoiceReporting[counter]" is missing from JSON.');
        assert(json[r'counter'] != null,
            'Required key "InvoiceReporting[counter]" has a null value in JSON.');
        assert(json.containsKey(r'uuid'),
            'Required key "InvoiceReporting[uuid]" is missing from JSON.');
        assert(json[r'uuid'] != null,
            'Required key "InvoiceReporting[uuid]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "InvoiceReporting[submitted_at]" is missing from JSON.');
        assert(json.containsKey(r'error'),
            'Required key "InvoiceReporting[error]" is missing from JSON.');
        return true;
      }());

      return InvoiceReporting(
        status: mapValueOfType<String>(json, r'status')!,
        counter: mapValueOfType<int>(json, r'counter')!,
        uuid: mapValueOfType<String>(json, r'uuid')!,
        submittedAt: mapDateTime(json, r'submitted_at', r''),
        error: mapValueOfType<String>(json, r'error'),
      );
    }
    return null;
  }

  static List<InvoiceReporting> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InvoiceReporting>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InvoiceReporting.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InvoiceReporting> mapFromJson(dynamic json) {
    final map = <String, InvoiceReporting>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InvoiceReporting.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InvoiceReporting-objects as value to a dart map
  static Map<String, List<InvoiceReporting>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InvoiceReporting>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InvoiceReporting.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
    'counter',
    'uuid',
    'submitted_at',
    'error',
  };
}
