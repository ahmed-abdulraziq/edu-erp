//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConductInput {
  /// Returns a new [ConductInput] instance.
  ConductInput({
    required this.studentId,
    required this.positive,
    required this.distinguished,
    required this.note,
  });

  String studentId;

  int positive;

  int distinguished;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConductInput &&
          other.studentId == studentId &&
          other.positive == positive &&
          other.distinguished == distinguished &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (positive.hashCode) +
      (distinguished.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'ConductInput[studentId=$studentId, positive=$positive, distinguished=$distinguished, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'positive'] = this.positive;
    json[r'distinguished'] = this.distinguished;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [ConductInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConductInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "ConductInput[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "ConductInput[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'positive'),
            'Required key "ConductInput[positive]" is missing from JSON.');
        assert(json[r'positive'] != null,
            'Required key "ConductInput[positive]" has a null value in JSON.');
        assert(json.containsKey(r'distinguished'),
            'Required key "ConductInput[distinguished]" is missing from JSON.');
        assert(json[r'distinguished'] != null,
            'Required key "ConductInput[distinguished]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "ConductInput[note]" is missing from JSON.');
        return true;
      }());

      return ConductInput(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        positive: mapValueOfType<int>(json, r'positive')!,
        distinguished: mapValueOfType<int>(json, r'distinguished')!,
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<ConductInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConductInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConductInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConductInput> mapFromJson(dynamic json) {
    final map = <String, ConductInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConductInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConductInput-objects as value to a dart map
  static Map<String, List<ConductInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConductInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConductInput.listFromJson(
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
    'positive',
    'distinguished',
    'note',
  };
}
