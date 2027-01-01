//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PortalSettings {
  /// Returns a new [PortalSettings] instance.
  PortalSettings({
    required this.fromGradeId,
    required this.eligible,
    required this.active,
  });

  String? fromGradeId;

  int eligible;

  int active;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PortalSettings &&
          other.fromGradeId == fromGradeId &&
          other.eligible == eligible &&
          other.active == active;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (fromGradeId == null ? 0 : fromGradeId!.hashCode) +
      (eligible.hashCode) +
      (active.hashCode);

  @override
  String toString() =>
      'PortalSettings[fromGradeId=$fromGradeId, eligible=$eligible, active=$active]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.fromGradeId != null) {
      json[r'from_grade_id'] = this.fromGradeId;
    } else {
      json[r'from_grade_id'] = null;
    }
    json[r'eligible'] = this.eligible;
    json[r'active'] = this.active;
    return json;
  }

  /// Returns a new [PortalSettings] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PortalSettings? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from_grade_id'),
            'Required key "PortalSettings[from_grade_id]" is missing from JSON.');
        assert(json.containsKey(r'eligible'),
            'Required key "PortalSettings[eligible]" is missing from JSON.');
        assert(json[r'eligible'] != null,
            'Required key "PortalSettings[eligible]" has a null value in JSON.');
        assert(json.containsKey(r'active'),
            'Required key "PortalSettings[active]" is missing from JSON.');
        assert(json[r'active'] != null,
            'Required key "PortalSettings[active]" has a null value in JSON.');
        return true;
      }());

      return PortalSettings(
        fromGradeId: mapValueOfType<String>(json, r'from_grade_id'),
        eligible: mapValueOfType<int>(json, r'eligible')!,
        active: mapValueOfType<int>(json, r'active')!,
      );
    }
    return null;
  }

  static List<PortalSettings> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PortalSettings>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PortalSettings.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PortalSettings> mapFromJson(dynamic json) {
    final map = <String, PortalSettings>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PortalSettings.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PortalSettings-objects as value to a dart map
  static Map<String, List<PortalSettings>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PortalSettings>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PortalSettings.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from_grade_id',
    'eligible',
    'active',
  };
}
