//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PrintableResult {
  /// Returns a new [PrintableResult] instance.
  PrintableResult({
    required this.releaseId,
    required this.kind,
    required this.academicYear,
    required this.termCode,
    required this.publishedAt,
    required this.documentId,
  });

  String releaseId;

  String kind;

  String academicYear;

  String termCode;

  DateTime publishedAt;

  String? documentId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PrintableResult &&
          other.releaseId == releaseId &&
          other.kind == kind &&
          other.academicYear == academicYear &&
          other.termCode == termCode &&
          other.publishedAt == publishedAt &&
          other.documentId == documentId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (releaseId.hashCode) +
      (kind.hashCode) +
      (academicYear.hashCode) +
      (termCode.hashCode) +
      (publishedAt.hashCode) +
      (documentId == null ? 0 : documentId!.hashCode);

  @override
  String toString() =>
      'PrintableResult[releaseId=$releaseId, kind=$kind, academicYear=$academicYear, termCode=$termCode, publishedAt=$publishedAt, documentId=$documentId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'release_id'] = this.releaseId;
    json[r'kind'] = this.kind;
    json[r'academic_year'] = this.academicYear;
    json[r'term_code'] = this.termCode;
    json[r'published_at'] = this.publishedAt.toUtc().toIso8601String();
    if (this.documentId != null) {
      json[r'document_id'] = this.documentId;
    } else {
      json[r'document_id'] = null;
    }
    return json;
  }

  /// Returns a new [PrintableResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PrintableResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'release_id'),
            'Required key "PrintableResult[release_id]" is missing from JSON.');
        assert(json[r'release_id'] != null,
            'Required key "PrintableResult[release_id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "PrintableResult[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "PrintableResult[kind]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "PrintableResult[academic_year]" is missing from JSON.');
        assert(json[r'academic_year'] != null,
            'Required key "PrintableResult[academic_year]" has a null value in JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "PrintableResult[term_code]" is missing from JSON.');
        assert(json[r'term_code'] != null,
            'Required key "PrintableResult[term_code]" has a null value in JSON.');
        assert(json.containsKey(r'published_at'),
            'Required key "PrintableResult[published_at]" is missing from JSON.');
        assert(json[r'published_at'] != null,
            'Required key "PrintableResult[published_at]" has a null value in JSON.');
        assert(json.containsKey(r'document_id'),
            'Required key "PrintableResult[document_id]" is missing from JSON.');
        return true;
      }());

      return PrintableResult(
        releaseId: mapValueOfType<String>(json, r'release_id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        academicYear: mapValueOfType<String>(json, r'academic_year')!,
        termCode: mapValueOfType<String>(json, r'term_code')!,
        publishedAt: mapDateTime(json, r'published_at', r'')!,
        documentId: mapValueOfType<String>(json, r'document_id'),
      );
    }
    return null;
  }

  static List<PrintableResult> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PrintableResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PrintableResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PrintableResult> mapFromJson(dynamic json) {
    final map = <String, PrintableResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PrintableResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PrintableResult-objects as value to a dart map
  static Map<String, List<PrintableResult>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PrintableResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PrintableResult.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'release_id',
    'kind',
    'academic_year',
    'term_code',
    'published_at',
    'document_id',
  };
}
