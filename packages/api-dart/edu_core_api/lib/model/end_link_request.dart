//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class EndLinkRequest {
  /// Returns a new [EndLinkRequest] instance.
  EndLinkRequest({
    required this.documentRef,
    required this.shortCode,
  });

  String? documentRef;

  String? shortCode;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is EndLinkRequest &&
          other.documentRef == documentRef &&
          other.shortCode == shortCode;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (documentRef == null ? 0 : documentRef!.hashCode) +
      (shortCode == null ? 0 : shortCode!.hashCode);

  @override
  String toString() =>
      'EndLinkRequest[documentRef=$documentRef, shortCode=$shortCode]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.documentRef != null) {
      json[r'document_ref'] = this.documentRef;
    } else {
      json[r'document_ref'] = null;
    }
    if (this.shortCode != null) {
      json[r'short_code'] = this.shortCode;
    } else {
      json[r'short_code'] = null;
    }
    return json;
  }

  /// Returns a new [EndLinkRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static EndLinkRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'document_ref'),
            'Required key "EndLinkRequest[document_ref]" is missing from JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "EndLinkRequest[short_code]" is missing from JSON.');
        return true;
      }());

      return EndLinkRequest(
        documentRef: mapValueOfType<String>(json, r'document_ref'),
        shortCode: mapValueOfType<String>(json, r'short_code'),
      );
    }
    return null;
  }

  static List<EndLinkRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <EndLinkRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = EndLinkRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, EndLinkRequest> mapFromJson(dynamic json) {
    final map = <String, EndLinkRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = EndLinkRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of EndLinkRequest-objects as value to a dart map
  static Map<String, List<EndLinkRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<EndLinkRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = EndLinkRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'document_ref',
    'short_code',
  };
}
