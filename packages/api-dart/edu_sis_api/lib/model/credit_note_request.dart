//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreditNoteRequest {
  /// Returns a new [CreditNoteRequest] instance.
  CreditNoteRequest({
    required this.requestId,
    required this.reasonCode,
    required this.note,
    this.lines = const [],
    required this.release,
  });

  String? requestId;

  String? reasonCode;

  String? note;

  List<CreditLineRequest>? lines;

  bool release;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditNoteRequest &&
          other.requestId == requestId &&
          other.reasonCode == reasonCode &&
          other.note == note &&
          _deepEquality.equals(other.lines, lines) &&
          other.release == release;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (requestId == null ? 0 : requestId!.hashCode) +
      (reasonCode == null ? 0 : reasonCode!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (lines == null ? 0 : lines!.hashCode) +
      (release.hashCode);

  @override
  String toString() =>
      'CreditNoteRequest[requestId=$requestId, reasonCode=$reasonCode, note=$note, lines=$lines, release=$release]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.requestId != null) {
      json[r'request_id'] = this.requestId;
    } else {
      json[r'request_id'] = null;
    }
    if (this.reasonCode != null) {
      json[r'reason_code'] = this.reasonCode;
    } else {
      json[r'reason_code'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.lines != null) {
      json[r'lines'] = this.lines;
    } else {
      json[r'lines'] = null;
    }
    json[r'release'] = this.release;
    return json;
  }

  /// Returns a new [CreditNoteRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreditNoteRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'request_id'),
            'Required key "CreditNoteRequest[request_id]" is missing from JSON.');
        assert(json.containsKey(r'reason_code'),
            'Required key "CreditNoteRequest[reason_code]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "CreditNoteRequest[note]" is missing from JSON.');
        assert(json.containsKey(r'lines'),
            'Required key "CreditNoteRequest[lines]" is missing from JSON.');
        assert(json.containsKey(r'release'),
            'Required key "CreditNoteRequest[release]" is missing from JSON.');
        assert(json[r'release'] != null,
            'Required key "CreditNoteRequest[release]" has a null value in JSON.');
        return true;
      }());

      return CreditNoteRequest(
        requestId: mapValueOfType<String>(json, r'request_id'),
        reasonCode: mapValueOfType<String>(json, r'reason_code'),
        note: mapValueOfType<String>(json, r'note'),
        lines: CreditLineRequest.listFromJson(json[r'lines']),
        release: mapValueOfType<bool>(json, r'release')!,
      );
    }
    return null;
  }

  static List<CreditNoteRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreditNoteRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreditNoteRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreditNoteRequest> mapFromJson(dynamic json) {
    final map = <String, CreditNoteRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreditNoteRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreditNoteRequest-objects as value to a dart map
  static Map<String, List<CreditNoteRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreditNoteRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreditNoteRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'request_id',
    'reason_code',
    'note',
    'lines',
    'release',
  };
}
