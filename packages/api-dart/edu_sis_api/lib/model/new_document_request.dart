//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NewDocumentRequest {
  /// Returns a new [NewDocumentRequest] instance.
  NewDocumentRequest({
    required this.kind,
    required this.addressedTo,
    required this.note,
  });

  String? kind;

  String? addressedTo;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NewDocumentRequest &&
          other.kind == kind &&
          other.addressedTo == addressedTo &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind == null ? 0 : kind!.hashCode) +
      (addressedTo == null ? 0 : addressedTo!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'NewDocumentRequest[kind=$kind, addressedTo=$addressedTo, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.kind != null) {
      json[r'kind'] = this.kind;
    } else {
      json[r'kind'] = null;
    }
    if (this.addressedTo != null) {
      json[r'addressed_to'] = this.addressedTo;
    } else {
      json[r'addressed_to'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [NewDocumentRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NewDocumentRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "NewDocumentRequest[kind]" is missing from JSON.');
        assert(json.containsKey(r'addressed_to'),
            'Required key "NewDocumentRequest[addressed_to]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "NewDocumentRequest[note]" is missing from JSON.');
        return true;
      }());

      return NewDocumentRequest(
        kind: mapValueOfType<String>(json, r'kind'),
        addressedTo: mapValueOfType<String>(json, r'addressed_to'),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<NewDocumentRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NewDocumentRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NewDocumentRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NewDocumentRequest> mapFromJson(dynamic json) {
    final map = <String, NewDocumentRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NewDocumentRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NewDocumentRequest-objects as value to a dart map
  static Map<String, List<NewDocumentRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NewDocumentRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NewDocumentRequest.listFromJson(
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
    'addressed_to',
    'note',
  };
}
