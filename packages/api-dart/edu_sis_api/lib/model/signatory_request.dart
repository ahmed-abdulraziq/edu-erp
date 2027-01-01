//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignatoryRequest {
  /// Returns a new [SignatoryRequest] instance.
  SignatoryRequest({
    required this.name,
    required this.title,
    this.campusId,
  });

  LocalizedText? name;

  LocalizedText? title;

  String? campusId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SignatoryRequest &&
          other.name == name &&
          other.title == title &&
          other.campusId == campusId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name == null ? 0 : name!.hashCode) +
      (title == null ? 0 : title!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode);

  @override
  String toString() =>
      'SignatoryRequest[name=$name, title=$title, campusId=$campusId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    return json;
  }

  /// Returns a new [SignatoryRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignatoryRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "SignatoryRequest[name]" is missing from JSON.');
        assert(json.containsKey(r'title'),
            'Required key "SignatoryRequest[title]" is missing from JSON.');
        return true;
      }());

      return SignatoryRequest(
        name: LocalizedText.fromJson(json[r'name']),
        title: LocalizedText.fromJson(json[r'title']),
        campusId: mapValueOfType<String>(json, r'campus_id'),
      );
    }
    return null;
  }

  static List<SignatoryRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SignatoryRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignatoryRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignatoryRequest> mapFromJson(dynamic json) {
    final map = <String, SignatoryRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignatoryRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignatoryRequest-objects as value to a dart map
  static Map<String, List<SignatoryRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SignatoryRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignatoryRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'title',
  };
}
