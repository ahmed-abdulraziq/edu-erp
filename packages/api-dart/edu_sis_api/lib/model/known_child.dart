//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class KnownChild {
  /// Returns a new [KnownChild] instance.
  KnownChild({
    required this.studentId,
    required this.name,
    required this.grade,
  });

  String studentId;

  LocalizedText name;

  LocalizedText? grade;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is KnownChild &&
          other.studentId == studentId &&
          other.name == name &&
          other.grade == grade;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (name.hashCode) +
      (grade == null ? 0 : grade!.hashCode);

  @override
  String toString() =>
      'KnownChild[studentId=$studentId, name=$name, grade=$grade]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'name'] = this.name;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    return json;
  }

  /// Returns a new [KnownChild] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static KnownChild? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "KnownChild[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "KnownChild[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "KnownChild[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "KnownChild[name]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "KnownChild[grade]" is missing from JSON.');
        return true;
      }());

      return KnownChild(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        grade: LocalizedText.fromJson(json[r'grade']),
      );
    }
    return null;
  }

  static List<KnownChild> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <KnownChild>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = KnownChild.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, KnownChild> mapFromJson(dynamic json) {
    final map = <String, KnownChild>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = KnownChild.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of KnownChild-objects as value to a dart map
  static Map<String, List<KnownChild>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<KnownChild>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = KnownChild.listFromJson(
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
    'name',
    'grade',
  };
}
