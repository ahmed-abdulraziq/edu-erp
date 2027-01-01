//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverActionInput {
  /// Returns a new [RolloverActionInput] instance.
  RolloverActionInput({
    required this.studentId,
    required this.action,
  });

  String? studentId;

  String? action;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverActionInput &&
          other.studentId == studentId &&
          other.action == action;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId == null ? 0 : studentId!.hashCode) +
      (action == null ? 0 : action!.hashCode);

  @override
  String toString() =>
      'RolloverActionInput[studentId=$studentId, action=$action]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.action != null) {
      json[r'action'] = this.action;
    } else {
      json[r'action'] = null;
    }
    return json;
  }

  /// Returns a new [RolloverActionInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverActionInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "RolloverActionInput[student_id]" is missing from JSON.');
        assert(json.containsKey(r'action'),
            'Required key "RolloverActionInput[action]" is missing from JSON.');
        return true;
      }());

      return RolloverActionInput(
        studentId: mapValueOfType<String>(json, r'student_id'),
        action: mapValueOfType<String>(json, r'action'),
      );
    }
    return null;
  }

  static List<RolloverActionInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverActionInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverActionInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverActionInput> mapFromJson(dynamic json) {
    final map = <String, RolloverActionInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverActionInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverActionInput-objects as value to a dart map
  static Map<String, List<RolloverActionInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverActionInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverActionInput.listFromJson(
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
    'action',
  };
}
