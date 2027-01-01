//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RefuseRequest {
  /// Returns a new [RefuseRequest] instance.
  RefuseRequest({
    required this.refusal,
    required this.answer,
  });

  String? refusal;

  String? answer;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RefuseRequest &&
          other.refusal == refusal &&
          other.answer == answer;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (refusal == null ? 0 : refusal!.hashCode) +
      (answer == null ? 0 : answer!.hashCode);

  @override
  String toString() => 'RefuseRequest[refusal=$refusal, answer=$answer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.refusal != null) {
      json[r'refusal'] = this.refusal;
    } else {
      json[r'refusal'] = null;
    }
    if (this.answer != null) {
      json[r'answer'] = this.answer;
    } else {
      json[r'answer'] = null;
    }
    return json;
  }

  /// Returns a new [RefuseRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RefuseRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'refusal'),
            'Required key "RefuseRequest[refusal]" is missing from JSON.');
        assert(json.containsKey(r'answer'),
            'Required key "RefuseRequest[answer]" is missing from JSON.');
        return true;
      }());

      return RefuseRequest(
        refusal: mapValueOfType<String>(json, r'refusal'),
        answer: mapValueOfType<String>(json, r'answer'),
      );
    }
    return null;
  }

  static List<RefuseRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RefuseRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RefuseRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RefuseRequest> mapFromJson(dynamic json) {
    final map = <String, RefuseRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RefuseRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RefuseRequest-objects as value to a dart map
  static Map<String, List<RefuseRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RefuseRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RefuseRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'refusal',
    'answer',
  };
}
