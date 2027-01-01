//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DeletionStep {
  /// Returns a new [DeletionStep] instance.
  DeletionStep({
    required this.by,
    required this.at,
  });

  LocalizedText by;

  DateTime at;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletionStep && other.by == by && other.at == at;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (by.hashCode) + (at.hashCode);

  @override
  String toString() => 'DeletionStep[by=$by, at=$at]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'by'] = this.by;
    json[r'at'] = this.at.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [DeletionStep] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DeletionStep? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'by'),
            'Required key "DeletionStep[by]" is missing from JSON.');
        assert(json[r'by'] != null,
            'Required key "DeletionStep[by]" has a null value in JSON.');
        assert(json.containsKey(r'at'),
            'Required key "DeletionStep[at]" is missing from JSON.');
        assert(json[r'at'] != null,
            'Required key "DeletionStep[at]" has a null value in JSON.');
        return true;
      }());

      return DeletionStep(
        by: LocalizedText.fromJson(json[r'by'])!,
        at: mapDateTime(json, r'at', r'')!,
      );
    }
    return null;
  }

  static List<DeletionStep> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DeletionStep>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DeletionStep.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DeletionStep> mapFromJson(dynamic json) {
    final map = <String, DeletionStep>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DeletionStep.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DeletionStep-objects as value to a dart map
  static Map<String, List<DeletionStep>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DeletionStep>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DeletionStep.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'by',
    'at',
  };
}
