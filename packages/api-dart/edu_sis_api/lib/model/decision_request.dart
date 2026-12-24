//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DecisionRequest {
  /// Returns a new [DecisionRequest] instance.
  DecisionRequest({
    required this.version,
    required this.message,
  });

  int? version;

  String? message;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DecisionRequest &&
          other.version == version &&
          other.message == message;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (message == null ? 0 : message!.hashCode);

  @override
  String toString() => 'DecisionRequest[version=$version, message=$message]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.message != null) {
      json[r'message'] = this.message;
    } else {
      json[r'message'] = null;
    }
    return json;
  }

  /// Returns a new [DecisionRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DecisionRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "DecisionRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'message'),
            'Required key "DecisionRequest[message]" is missing from JSON.');
        return true;
      }());

      return DecisionRequest(
        version: mapValueOfType<int>(json, r'version'),
        message: mapValueOfType<String>(json, r'message'),
      );
    }
    return null;
  }

  static List<DecisionRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DecisionRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DecisionRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DecisionRequest> mapFromJson(dynamic json) {
    final map = <String, DecisionRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DecisionRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DecisionRequest-objects as value to a dart map
  static Map<String, List<DecisionRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DecisionRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DecisionRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'message',
  };
}
