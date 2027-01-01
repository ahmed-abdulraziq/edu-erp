//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class HealthRecord {
  /// Returns a new [HealthRecord] instance.
  HealthRecord({
    required this.studentId,
    required this.allergies,
    required this.conditions,
    required this.medications,
    required this.transportSafetyNotes,
    required this.updatedAt,
  });

  String studentId;

  String? allergies;

  String? conditions;

  String? medications;

  String? transportSafetyNotes;

  DateTime? updatedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is HealthRecord &&
          other.studentId == studentId &&
          other.allergies == allergies &&
          other.conditions == conditions &&
          other.medications == medications &&
          other.transportSafetyNotes == transportSafetyNotes &&
          other.updatedAt == updatedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (allergies == null ? 0 : allergies!.hashCode) +
      (conditions == null ? 0 : conditions!.hashCode) +
      (medications == null ? 0 : medications!.hashCode) +
      (transportSafetyNotes == null ? 0 : transportSafetyNotes!.hashCode) +
      (updatedAt == null ? 0 : updatedAt!.hashCode);

  @override
  String toString() =>
      'HealthRecord[studentId=$studentId, allergies=$allergies, conditions=$conditions, medications=$medications, transportSafetyNotes=$transportSafetyNotes, updatedAt=$updatedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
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
    if (this.updatedAt != null) {
      json[r'updated_at'] = this.updatedAt!.toUtc().toIso8601String();
    } else {
      json[r'updated_at'] = null;
    }
    return json;
  }

  /// Returns a new [HealthRecord] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static HealthRecord? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "HealthRecord[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "HealthRecord[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'allergies'),
            'Required key "HealthRecord[allergies]" is missing from JSON.');
        assert(json.containsKey(r'conditions'),
            'Required key "HealthRecord[conditions]" is missing from JSON.');
        assert(json.containsKey(r'medications'),
            'Required key "HealthRecord[medications]" is missing from JSON.');
        assert(json.containsKey(r'transport_safety_notes'),
            'Required key "HealthRecord[transport_safety_notes]" is missing from JSON.');
        assert(json.containsKey(r'updated_at'),
            'Required key "HealthRecord[updated_at]" is missing from JSON.');
        return true;
      }());

      return HealthRecord(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        allergies: mapValueOfType<String>(json, r'allergies'),
        conditions: mapValueOfType<String>(json, r'conditions'),
        medications: mapValueOfType<String>(json, r'medications'),
        transportSafetyNotes:
            mapValueOfType<String>(json, r'transport_safety_notes'),
        updatedAt: mapDateTime(json, r'updated_at', r''),
      );
    }
    return null;
  }

  static List<HealthRecord> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <HealthRecord>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = HealthRecord.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, HealthRecord> mapFromJson(dynamic json) {
    final map = <String, HealthRecord>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = HealthRecord.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of HealthRecord-objects as value to a dart map
  static Map<String, List<HealthRecord>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<HealthRecord>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = HealthRecord.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'allergies',
    'conditions',
    'medications',
    'transport_safety_notes',
    'updated_at',
  };
}
