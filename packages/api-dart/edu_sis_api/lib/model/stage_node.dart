//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StageNode {
  /// Returns a new [StageNode] instance.
  StageNode({
    required this.id,
    required this.code,
    required this.name,
    this.grades = const [],
  });

  String id;

  String code;

  LocalizedText name;

  List<GradeNode> grades;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StageNode &&
          other.id == id &&
          other.code == code &&
          other.name == name &&
          _deepEquality.equals(other.grades, grades);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (code.hashCode) + (name.hashCode) + (grades.hashCode);

  @override
  String toString() =>
      'StageNode[id=$id, code=$code, name=$name, grades=$grades]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'grades'] = this.grades;
    return json;
  }

  /// Returns a new [StageNode] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StageNode? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StageNode[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StageNode[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "StageNode[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "StageNode[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "StageNode[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "StageNode[name]" has a null value in JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "StageNode[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "StageNode[grades]" has a null value in JSON.');
        return true;
      }());

      return StageNode(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        grades: GradeNode.listFromJson(json[r'grades']),
      );
    }
    return null;
  }

  static List<StageNode> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StageNode>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StageNode.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StageNode> mapFromJson(dynamic json) {
    final map = <String, StageNode>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StageNode.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StageNode-objects as value to a dart map
  static Map<String, List<StageNode>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StageNode>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StageNode.listFromJson(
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
    'code',
    'name',
    'grades',
  };
}
