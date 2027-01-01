//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HealthRecordUpdate {
  /// Returns a new [HealthRecordUpdate] instance.
  HealthRecordUpdate({
    required this.allergies,
    required this.conditions,
    required this.medications,
    required this.transportSafetyNotes,
  });

  String? allergies;

  String? conditions;

  String? medications;

  String? transportSafetyNotes;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthRecordUpdate &&
          other.allergies == allergies &&
          other.conditions == conditions &&
          other.medications == medications &&
          other.transportSafetyNotes == transportSafetyNotes;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (allergies == null ? 0 : allergies!.hashCode) +
      (conditions == null ? 0 : conditions!.hashCode) +
      (medications == null ? 0 : medications!.hashCode) +
      (transportSafetyNotes == null ? 0 : transportSafetyNotes!.hashCode);

  @override
  String toString() =>
      'HealthRecordUpdate[allergies=$allergies, conditions=$conditions, medications=$medications, transportSafetyNotes=$transportSafetyNotes]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.allergies != null) {
      json[r'allergies'] = this.allergies;
    } else {
      json[r'allergies'] = null;
    }
    if (this.conditions != null) {
      json[r'conditions'] = this.conditions;
    } else {
      json[r'conditions'] = null;
    }
    if (this.medications != null) {
      json[r'medications'] = this.medications;
    } else {
      json[r'medications'] = null;
    }
    if (this.transportSafetyNotes != null) {
      json[r'transport_safety_notes'] = this.transportSafetyNotes;
    } else {
      json[r'transport_safety_notes'] = null;
    }
    return json;
  }

  /// Returns a new [HealthRecordUpdate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HealthRecordUpdate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'allergies'),
            'Required key "HealthRecordUpdate[allergies]" is missing from JSON.');
        assert(json.containsKey(r'conditions'),
            'Required key "HealthRecordUpdate[conditions]" is missing from JSON.');
        assert(json.containsKey(r'medications'),
            'Required key "HealthRecordUpdate[medications]" is missing from JSON.');
        assert(json.containsKey(r'transport_safety_notes'),
            'Required key "HealthRecordUpdate[transport_safety_notes]" is missing from JSON.');
        return true;
      }());

      return HealthRecordUpdate(
        allergies: mapValueOfType<String>(json, r'allergies'),
        conditions: mapValueOfType<String>(json, r'conditions'),
        medications: mapValueOfType<String>(json, r'medications'),
        transportSafetyNotes:
            mapValueOfType<String>(json, r'transport_safety_notes'),
      );
    }
    return null;
  }

  static List<HealthRecordUpdate> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HealthRecordUpdate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HealthRecordUpdate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HealthRecordUpdate> mapFromJson(dynamic json) {
    final map = <String, HealthRecordUpdate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HealthRecordUpdate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HealthRecordUpdate-objects as value to a dart map
  static Map<String, List<HealthRecordUpdate>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HealthRecordUpdate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HealthRecordUpdate.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'allergies',
    'conditions',
    'medications',
    'transport_safety_notes',
  };
}
