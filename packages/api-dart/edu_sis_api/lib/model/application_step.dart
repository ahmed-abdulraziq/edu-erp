//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplicationStep {
  /// Returns a new [ApplicationStep] instance.
  ApplicationStep({
    required this.kind,
    required this.message,
    required this.internalNote,
    required this.by,
    required this.at,
    required this.noticeStatus,
  });

  String kind;

  String? message;

  String? internalNote;

  LocalizedText? by;

  DateTime at;

  String? noticeStatus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplicationStep &&
          other.kind == kind &&
          other.message == message &&
          other.internalNote == internalNote &&
          other.by == by &&
          other.at == at &&
          other.noticeStatus == noticeStatus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (message == null ? 0 : message!.hashCode) +
      (internalNote == null ? 0 : internalNote!.hashCode) +
      (by == null ? 0 : by!.hashCode) +
      (at.hashCode) +
      (noticeStatus == null ? 0 : noticeStatus!.hashCode);

  @override
  String toString() =>
      'ApplicationStep[kind=$kind, message=$message, internalNote=$internalNote, by=$by, at=$at, noticeStatus=$noticeStatus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    if (this.message != null) {
      json[r'message'] = this.message;
    } else {
      json[r'message'] = null;
    }
    if (this.internalNote != null) {
      json[r'internal_note'] = this.internalNote;
    } else {
      json[r'internal_note'] = null;
    }
    if (this.by != null) {
      json[r'by'] = this.by;
    } else {
      json[r'by'] = null;
    }
    json[r'at'] = this.at.toUtc().toIso8601String();
    if (this.noticeStatus != null) {
      json[r'notice_status'] = this.noticeStatus;
    } else {
      json[r'notice_status'] = null;
    }
    return json;
  }

  /// Returns a new [ApplicationStep] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplicationStep? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "ApplicationStep[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "ApplicationStep[kind]" has a null value in JSON.');
        assert(json.containsKey(r'message'),
            'Required key "ApplicationStep[message]" is missing from JSON.');
        assert(json.containsKey(r'internal_note'),
            'Required key "ApplicationStep[internal_note]" is missing from JSON.');
        assert(json.containsKey(r'by'),
            'Required key "ApplicationStep[by]" is missing from JSON.');
        assert(json.containsKey(r'at'),
            'Required key "ApplicationStep[at]" is missing from JSON.');
        assert(json[r'at'] != null,
            'Required key "ApplicationStep[at]" has a null value in JSON.');
        assert(json.containsKey(r'notice_status'),
            'Required key "ApplicationStep[notice_status]" is missing from JSON.');
        return true;
      }());

      return ApplicationStep(
        kind: mapValueOfType<String>(json, r'kind')!,
        message: mapValueOfType<String>(json, r'message'),
        internalNote: mapValueOfType<String>(json, r'internal_note'),
        by: LocalizedText.fromJson(json[r'by']),
        at: mapDateTime(json, r'at', r'')!,
        noticeStatus: mapValueOfType<String>(json, r'notice_status'),
      );
    }
    return null;
  }

  static List<ApplicationStep> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplicationStep>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplicationStep.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplicationStep> mapFromJson(dynamic json) {
    final map = <String, ApplicationStep>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplicationStep.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplicationStep-objects as value to a dart map
  static Map<String, List<ApplicationStep>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplicationStep>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplicationStep.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'message',
    'internal_note',
    'by',
    'at',
    'notice_status',
  };
}
