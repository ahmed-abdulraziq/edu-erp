//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AssignmentItem {
  /// Returns a new [AssignmentItem] instance.
  AssignmentItem({
    required this.id,
    required this.subject,
    required this.teacher,
    required this.isHomeroom,
  });

  String id;

  SubjectItem? subject;

  PersonRef teacher;

  bool isHomeroom;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AssignmentItem &&
          other.id == id &&
          other.subject == subject &&
          other.teacher == teacher &&
          other.isHomeroom == isHomeroom;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (subject == null ? 0 : subject!.hashCode) +
      (teacher.hashCode) +
      (isHomeroom.hashCode);

  @override
  String toString() =>
      'AssignmentItem[id=$id, subject=$subject, teacher=$teacher, isHomeroom=$isHomeroom]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    if (this.subject != null) {
      json[r'subject'] = this.subject;
    } else {
      json[r'subject'] = null;
    }
    json[r'teacher'] = this.teacher;
    json[r'is_homeroom'] = this.isHomeroom;
    return json;
  }

  /// Returns a new [AssignmentItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AssignmentItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "AssignmentItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "AssignmentItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'subject'),
            'Required key "AssignmentItem[subject]" is missing from JSON.');
        assert(json.containsKey(r'teacher'),
            'Required key "AssignmentItem[teacher]" is missing from JSON.');
        assert(json[r'teacher'] != null,
            'Required key "AssignmentItem[teacher]" has a null value in JSON.');
        assert(json.containsKey(r'is_homeroom'),
            'Required key "AssignmentItem[is_homeroom]" is missing from JSON.');
        assert(json[r'is_homeroom'] != null,
            'Required key "AssignmentItem[is_homeroom]" has a null value in JSON.');
        return true;
      }());

      return AssignmentItem(
        id: mapValueOfType<String>(json, r'id')!,
        subject: SubjectItem.fromJson(json[r'subject']),
        teacher: PersonRef.fromJson(json[r'teacher'])!,
        isHomeroom: mapValueOfType<bool>(json, r'is_homeroom')!,
      );
    }
    return null;
  }

  static List<AssignmentItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AssignmentItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AssignmentItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AssignmentItem> mapFromJson(dynamic json) {
    final map = <String, AssignmentItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AssignmentItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AssignmentItem-objects as value to a dart map
  static Map<String, List<AssignmentItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AssignmentItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AssignmentItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'subject',
    'teacher',
    'is_homeroom',
  };
}
