//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssueDocumentRequest {
  /// Returns a new [IssueDocumentRequest] instance.
  IssueDocumentRequest({
    required this.studentId,
    required this.kind,
    required this.releaseId,
    required this.addressedTo,
    required this.body,
    required this.visibleToGuardian,
    required this.requestId,
  });

  String? studentId;

  String? kind;

  String? releaseId;

  String? addressedTo;

  LocalizedText? body;

  bool? visibleToGuardian;

  String? requestId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssueDocumentRequest &&
          other.studentId == studentId &&
          other.kind == kind &&
          other.releaseId == releaseId &&
          other.addressedTo == addressedTo &&
          other.body == body &&
          other.visibleToGuardian == visibleToGuardian &&
          other.requestId == requestId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId == null ? 0 : studentId!.hashCode) +
      (kind == null ? 0 : kind!.hashCode) +
      (releaseId == null ? 0 : releaseId!.hashCode) +
      (addressedTo == null ? 0 : addressedTo!.hashCode) +
      (body == null ? 0 : body!.hashCode) +
      (visibleToGuardian == null ? 0 : visibleToGuardian!.hashCode) +
      (requestId == null ? 0 : requestId!.hashCode);

  @override
  String toString() =>
      'IssueDocumentRequest[studentId=$studentId, kind=$kind, releaseId=$releaseId, addressedTo=$addressedTo, body=$body, visibleToGuardian=$visibleToGuardian, requestId=$requestId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.releaseId != null) {
      json[r'release_id'] = this.releaseId;
    } else {
      json[r'release_id'] = null;
    }
    if (this.addressedTo != null) {
      json[r'addressed_to'] = this.addressedTo;
    } else {
      json[r'addressed_to'] = null;
    }
    if (this.body != null) {
      json[r'body'] = this.body;
    } else {
      json[r'body'] = null;
    }
    if (this.visibleToGuardian != null) {
      json[r'visible_to_guardian'] = this.visibleToGuardian;
    } else {
      json[r'visible_to_guardian'] = null;
    }
    if (this.requestId != null) {
      json[r'request_id'] = this.requestId;
    } else {
      json[r'request_id'] = null;
    }
    return json;
  }

  /// Returns a new [IssueDocumentRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssueDocumentRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "IssueDocumentRequest[student_id]" is missing from JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "IssueDocumentRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'release_id'),
            'Required key "IssueDocumentRequest[release_id]" is missing from JSON.');
        assert(json.containsKey(r'addressed_to'),
            'Required key "IssueDocumentRequest[addressed_to]" is missing from JSON.');
        assert(json.containsKey(r'body'),
            'Required key "IssueDocumentRequest[body]" is missing from JSON.');
        assert(json.containsKey(r'visible_to_guardian'),
            'Required key "IssueDocumentRequest[visible_to_guardian]" is missing from JSON.');
        assert(json.containsKey(r'request_id'),
            'Required key "IssueDocumentRequest[request_id]" is missing from JSON.');
        return true;
      }());

      return IssueDocumentRequest(
        studentId: mapValueOfType<String>(json, r'student_id'),
        kind: mapValueOfType<String>(json, r'kind'),
        releaseId: mapValueOfType<String>(json, r'release_id'),
        addressedTo: mapValueOfType<String>(json, r'addressed_to'),
        body: LocalizedText.fromJson(json[r'body']),
        visibleToGuardian: mapValueOfType<bool>(json, r'visible_to_guardian'),
        requestId: mapValueOfType<String>(json, r'request_id'),
      );
    }
    return null;
  }

  static List<IssueDocumentRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssueDocumentRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssueDocumentRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssueDocumentRequest> mapFromJson(dynamic json) {
    final map = <String, IssueDocumentRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssueDocumentRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssueDocumentRequest-objects as value to a dart map
  static Map<String, List<IssueDocumentRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssueDocumentRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssueDocumentRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'kind',
    'release_id',
    'addressed_to',
    'body',
    'visible_to_guardian',
    'request_id',
  };
}
