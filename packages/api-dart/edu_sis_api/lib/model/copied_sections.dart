//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CopiedSections {
  /// Returns a new [CopiedSections] instance.
  CopiedSections({
    required this.copied,
  });

  int copied;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CopiedSections && other.copied == copied;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (copied.hashCode);

  @override
  String toString() => 'CopiedSections[copied=$copied]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'copied'] = this.copied;
    return json;
  }

  /// Returns a new [CopiedSections] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CopiedSections? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'copied'),
            'Required key "CopiedSections[copied]" is missing from JSON.');
        assert(json[r'copied'] != null,
            'Required key "CopiedSections[copied]" has a null value in JSON.');
        return true;
      }());

      return CopiedSections(
        copied: mapValueOfType<int>(json, r'copied')!,
      );
    }
    return null;
  }

  static List<CopiedSections> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CopiedSections>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CopiedSections.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CopiedSections> mapFromJson(dynamic json) {
    final map = <String, CopiedSections>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CopiedSections.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CopiedSections-objects as value to a dart map
  static Map<String, List<CopiedSections>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CopiedSections>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CopiedSections.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'copied',
  };
}
