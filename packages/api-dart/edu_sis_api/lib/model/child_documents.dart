//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ChildDocuments {
  /// Returns a new [ChildDocuments] instance.
  ChildDocuments({
    this.documents = const [],
    this.results = const [],
    this.requests = const [],
  });

  List<DocumentRow> documents;

  List<PrintableResult> results;

  List<DocumentRequestRow> requests;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ChildDocuments &&
          _deepEquality.equals(other.documents, documents) &&
          _deepEquality.equals(other.results, results) &&
          _deepEquality.equals(other.requests, requests);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (documents.hashCode) + (results.hashCode) + (requests.hashCode);

  @override
  String toString() =>
      'ChildDocuments[documents=$documents, results=$results, requests=$requests]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'documents'] = this.documents;
    json[r'results'] = this.results;
    json[r'requests'] = this.requests;
    return json;
  }

  /// Returns a new [ChildDocuments] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ChildDocuments? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'documents'),
            'Required key "ChildDocuments[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "ChildDocuments[documents]" has a null value in JSON.');
        assert(json.containsKey(r'results'),
            'Required key "ChildDocuments[results]" is missing from JSON.');
        assert(json[r'results'] != null,
            'Required key "ChildDocuments[results]" has a null value in JSON.');
        assert(json.containsKey(r'requests'),
            'Required key "ChildDocuments[requests]" is missing from JSON.');
        assert(json[r'requests'] != null,
            'Required key "ChildDocuments[requests]" has a null value in JSON.');
        return true;
      }());

      return ChildDocuments(
        documents: DocumentRow.listFromJson(json[r'documents']),
        results: PrintableResult.listFromJson(json[r'results']),
        requests: DocumentRequestRow.listFromJson(json[r'requests']),
      );
    }
    return null;
  }

  static List<ChildDocuments> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ChildDocuments>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ChildDocuments.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ChildDocuments> mapFromJson(dynamic json) {
    final map = <String, ChildDocuments>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ChildDocuments.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ChildDocuments-objects as value to a dart map
  static Map<String, List<ChildDocuments>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ChildDocuments>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ChildDocuments.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'documents',
    'results',
    'requests',
  };
}
