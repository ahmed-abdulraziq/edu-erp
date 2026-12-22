//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TemplateRequest {
  /// Returns a new [TemplateRequest] instance.
  TemplateRequest({
    this.stages = const [],
  });

  List<String>? stages;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TemplateRequest && _deepEquality.equals(other.stages, stages);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (stages == null ? 0 : stages!.hashCode);

  @override
  String toString() => 'TemplateRequest[stages=$stages]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.stages != null) {
      json[r'stages'] = this.stages;
    } else {
      json[r'stages'] = null;
    }
    return json;
  }

  /// Returns a new [TemplateRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TemplateRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'stages'),
            'Required key "TemplateRequest[stages]" is missing from JSON.');
        return true;
      }());

      return TemplateRequest(
        stages: json[r'stages'] is Iterable
            ? (json[r'stages'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<TemplateRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TemplateRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TemplateRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TemplateRequest> mapFromJson(dynamic json) {
    final map = <String, TemplateRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TemplateRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TemplateRequest-objects as value to a dart map
  static Map<String, List<TemplateRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TemplateRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TemplateRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'stages',
  };
}
