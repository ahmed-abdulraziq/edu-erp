//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MarkInput {
  /// Returns a new [MarkInput] instance.
  MarkInput({
    required this.studentId,
    required this.itemId,
    required this.score,
    required this.absence,
    required this.level,
    required this.note,
  });

  String studentId;

  String itemId;

  double? score;

  String? absence;

  String? level;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MarkInput &&
          other.studentId == studentId &&
          other.itemId == itemId &&
          other.score == score &&
          other.absence == absence &&
          other.level == level &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (itemId.hashCode) +
      (score == null ? 0 : score!.hashCode) +
      (absence == null ? 0 : absence!.hashCode) +
      (level == null ? 0 : level!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() =>
      'MarkInput[studentId=$studentId, itemId=$itemId, score=$score, absence=$absence, level=$level, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'item_id'] = this.itemId;
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    if (this.level != null) {
      json[r'level'] = this.level;
    } else {
      json[r'level'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [MarkInput] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MarkInput? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "MarkInput[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "MarkInput[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'item_id'),
            'Required key "MarkInput[item_id]" is missing from JSON.');
        assert(json[r'item_id'] != null,
            'Required key "MarkInput[item_id]" has a null value in JSON.');
        assert(json.containsKey(r'score'),
            'Required key "MarkInput[score]" is missing from JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "MarkInput[absence]" is missing from JSON.');
        assert(json.containsKey(r'level'),
            'Required key "MarkInput[level]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "MarkInput[note]" is missing from JSON.');
        return true;
      }());

      return MarkInput(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        itemId: mapValueOfType<String>(json, r'item_id')!,
        score: mapValueOfType<double>(json, r'score'),
        absence: mapValueOfType<String>(json, r'absence'),
        level: mapValueOfType<String>(json, r'level'),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<MarkInput> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MarkInput>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MarkInput.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MarkInput> mapFromJson(dynamic json) {
    final map = <String, MarkInput>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MarkInput.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MarkInput-objects as value to a dart map
  static Map<String, List<MarkInput>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MarkInput>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MarkInput.listFromJson(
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
    'item_id',
    'score',
    'absence',
    'level',
    'note',
  };
}
