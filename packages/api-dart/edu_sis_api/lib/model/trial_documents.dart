//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TrialDocuments {
  /// Returns a new [TrialDocuments] instance.
  TrialDocuments({
    required this.invoices,
    required this.payments,
    required this.documents,
    required this.messages,
  });

  int invoices;

  int payments;

  int documents;

  int messages;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrialDocuments &&
          other.invoices == invoices &&
          other.payments == payments &&
          other.documents == documents &&
          other.messages == messages;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (invoices.hashCode) +
      (payments.hashCode) +
      (documents.hashCode) +
      (messages.hashCode);

  @override
  String toString() =>
      'TrialDocuments[invoices=$invoices, payments=$payments, documents=$documents, messages=$messages]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'invoices'] = this.invoices;
    json[r'payments'] = this.payments;
    json[r'documents'] = this.documents;
    json[r'messages'] = this.messages;
    return json;
  }

  /// Returns a new [TrialDocuments] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TrialDocuments? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'invoices'),
            'Required key "TrialDocuments[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "TrialDocuments[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'payments'),
            'Required key "TrialDocuments[payments]" is missing from JSON.');
        assert(json[r'payments'] != null,
            'Required key "TrialDocuments[payments]" has a null value in JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "TrialDocuments[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "TrialDocuments[documents]" has a null value in JSON.');
        assert(json.containsKey(r'messages'),
            'Required key "TrialDocuments[messages]" is missing from JSON.');
        assert(json[r'messages'] != null,
            'Required key "TrialDocuments[messages]" has a null value in JSON.');
        return true;
      }());

      return TrialDocuments(
        invoices: mapValueOfType<int>(json, r'invoices')!,
        payments: mapValueOfType<int>(json, r'payments')!,
        documents: mapValueOfType<int>(json, r'documents')!,
        messages: mapValueOfType<int>(json, r'messages')!,
      );
    }
    return null;
  }

  static List<TrialDocuments> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TrialDocuments>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TrialDocuments.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TrialDocuments> mapFromJson(dynamic json) {
    final map = <String, TrialDocuments>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TrialDocuments.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TrialDocuments-objects as value to a dart map
  static Map<String, List<TrialDocuments>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TrialDocuments>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TrialDocuments.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'invoices',
    'payments',
    'documents',
    'messages',
  };
}
