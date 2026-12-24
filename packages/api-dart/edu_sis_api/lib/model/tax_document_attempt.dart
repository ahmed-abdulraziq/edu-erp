//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TaxDocumentAttempt {
  /// Returns a new [TaxDocumentAttempt] instance.
  TaxDocumentAttempt({
    required this.counter,
    required this.uuid,
    required this.status,
    required this.signedAt,
    required this.submittedAt,
    required this.error,
  });

  int counter;

  String uuid;

  String status;

  DateTime signedAt;

  DateTime? submittedAt;

  String? error;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TaxDocumentAttempt &&
          other.counter == counter &&
          other.uuid == uuid &&
          other.status == status &&
          other.signedAt == signedAt &&
          other.submittedAt == submittedAt &&
          other.error == error;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (counter.hashCode) +
      (uuid.hashCode) +
      (status.hashCode) +
      (signedAt.hashCode) +
      (submittedAt == null ? 0 : submittedAt!.hashCode) +
      (error == null ? 0 : error!.hashCode);

  @override
  String toString() =>
      'TaxDocumentAttempt[counter=$counter, uuid=$uuid, status=$status, signedAt=$signedAt, submittedAt=$submittedAt, error=$error]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'counter'] = this.counter;
    json[r'uuid'] = this.uuid;
    json[r'status'] = this.status;
    json[r'signed_at'] = this.signedAt.toUtc().toIso8601String();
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

  /// Returns a new [TaxDocumentAttempt] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TaxDocumentAttempt? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'counter'),
            'Required key "TaxDocumentAttempt[counter]" is missing from JSON.');
        assert(json[r'counter'] != null,
            'Required key "TaxDocumentAttempt[counter]" has a null value in JSON.');
        assert(json.containsKey(r'uuid'),
            'Required key "TaxDocumentAttempt[uuid]" is missing from JSON.');
        assert(json[r'uuid'] != null,
            'Required key "TaxDocumentAttempt[uuid]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "TaxDocumentAttempt[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "TaxDocumentAttempt[status]" has a null value in JSON.');
        assert(json.containsKey(r'signed_at'),
            'Required key "TaxDocumentAttempt[signed_at]" is missing from JSON.');
        assert(json[r'signed_at'] != null,
            'Required key "TaxDocumentAttempt[signed_at]" has a null value in JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "TaxDocumentAttempt[submitted_at]" is missing from JSON.');
        assert(json.containsKey(r'error'),
            'Required key "TaxDocumentAttempt[error]" is missing from JSON.');
        return true;
      }());

      return TaxDocumentAttempt(
        counter: mapValueOfType<int>(json, r'counter')!,
        uuid: mapValueOfType<String>(json, r'uuid')!,
        status: mapValueOfType<String>(json, r'status')!,
        signedAt: mapDateTime(json, r'signed_at', r'')!,
        submittedAt: mapDateTime(json, r'submitted_at', r''),
        error: mapValueOfType<String>(json, r'error'),
      );
    }
    return null;
  }

  static List<TaxDocumentAttempt> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TaxDocumentAttempt>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TaxDocumentAttempt.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TaxDocumentAttempt> mapFromJson(dynamic json) {
    final map = <String, TaxDocumentAttempt>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TaxDocumentAttempt.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TaxDocumentAttempt-objects as value to a dart map
  static Map<String, List<TaxDocumentAttempt>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TaxDocumentAttempt>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TaxDocumentAttempt.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'counter',
    'uuid',
    'status',
    'signed_at',
    'submitted_at',
    'error',
  };
}
