//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplicationFile {
  /// Returns a new [ApplicationFile] instance.
  ApplicationFile({
    required this.id,
    required this.documentId,
    required this.document,
    required this.contentType,
    required this.size,
    required this.uploadedAt,
    required this.link,
  });

  String id;

  String documentId;

  LocalizedText document;

  String contentType;

  int size;

  DateTime uploadedAt;

  FileLink link;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplicationFile &&
          other.id == id &&
          other.documentId == documentId &&
          other.document == document &&
          other.contentType == contentType &&
          other.size == size &&
          other.uploadedAt == uploadedAt &&
          other.link == link;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (documentId.hashCode) +
      (document.hashCode) +
      (contentType.hashCode) +
      (size.hashCode) +
      (uploadedAt.hashCode) +
      (link.hashCode);

  @override
  String toString() =>
      'ApplicationFile[id=$id, documentId=$documentId, document=$document, contentType=$contentType, size=$size, uploadedAt=$uploadedAt, link=$link]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'document_id'] = this.documentId;
    json[r'document'] = this.document;
    json[r'content_type'] = this.contentType;
    json[r'size'] = this.size;
    json[r'uploaded_at'] = this.uploadedAt.toUtc().toIso8601String();
    json[r'link'] = this.link;
    return json;
  }

  /// Returns a new [ApplicationFile] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplicationFile? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "ApplicationFile[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "ApplicationFile[id]" has a null value in JSON.');
        assert(json.containsKey(r'document_id'),
            'Required key "ApplicationFile[document_id]" is missing from JSON.');
        assert(json[r'document_id'] != null,
            'Required key "ApplicationFile[document_id]" has a null value in JSON.');
        assert(json.containsKey(r'document'),
            'Required key "ApplicationFile[document]" is missing from JSON.');
        assert(json[r'document'] != null,
            'Required key "ApplicationFile[document]" has a null value in JSON.');
        assert(json.containsKey(r'content_type'),
            'Required key "ApplicationFile[content_type]" is missing from JSON.');
        assert(json[r'content_type'] != null,
            'Required key "ApplicationFile[content_type]" has a null value in JSON.');
        assert(json.containsKey(r'size'),
            'Required key "ApplicationFile[size]" is missing from JSON.');
        assert(json[r'size'] != null,
            'Required key "ApplicationFile[size]" has a null value in JSON.');
        assert(json.containsKey(r'uploaded_at'),
            'Required key "ApplicationFile[uploaded_at]" is missing from JSON.');
        assert(json[r'uploaded_at'] != null,
            'Required key "ApplicationFile[uploaded_at]" has a null value in JSON.');
        assert(json.containsKey(r'link'),
            'Required key "ApplicationFile[link]" is missing from JSON.');
        assert(json[r'link'] != null,
            'Required key "ApplicationFile[link]" has a null value in JSON.');
        return true;
      }());

      return ApplicationFile(
        id: mapValueOfType<String>(json, r'id')!,
        documentId: mapValueOfType<String>(json, r'document_id')!,
        document: LocalizedText.fromJson(json[r'document'])!,
        contentType: mapValueOfType<String>(json, r'content_type')!,
        size: mapValueOfType<int>(json, r'size')!,
        uploadedAt: mapDateTime(json, r'uploaded_at', r'')!,
        link: FileLink.fromJson(json[r'link'])!,
      );
    }
    return null;
  }

  static List<ApplicationFile> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplicationFile>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplicationFile.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplicationFile> mapFromJson(dynamic json) {
    final map = <String, ApplicationFile>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplicationFile.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplicationFile-objects as value to a dart map
  static Map<String, List<ApplicationFile>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplicationFile>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplicationFile.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'document_id',
    'document',
    'content_type',
    'size',
    'uploaded_at',
    'link',
  };
}
