//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeNode {
  /// Returns a new [GradeNode] instance.
  GradeNode({
    required this.id,
    required this.code,
    required this.order,
    required this.name,
    required this.enrolled,
    required this.capacity,
    this.sections = const [],
  });

  String id;

  String code;

  int order;

  LocalizedText name;

  int enrolled;

  int capacity;

  List<SectionNode> sections;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeNode &&
          other.id == id &&
          other.code == code &&
          other.order == order &&
          other.name == name &&
          other.enrolled == enrolled &&
          other.capacity == capacity &&
          _deepEquality.equals(other.sections, sections);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (code.hashCode) +
      (order.hashCode) +
      (name.hashCode) +
      (enrolled.hashCode) +
      (capacity.hashCode) +
      (sections.hashCode);

  @override
  String toString() =>
      'GradeNode[id=$id, code=$code, order=$order, name=$name, enrolled=$enrolled, capacity=$capacity, sections=$sections]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'order'] = this.order;
    json[r'name'] = this.name;
    json[r'enrolled'] = this.enrolled;
    json[r'capacity'] = this.capacity;
    json[r'sections'] = this.sections;
    return json;
  }

  /// Returns a new [GradeNode] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeNode? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "GradeNode[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "GradeNode[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "GradeNode[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "GradeNode[code]" has a null value in JSON.');
        assert(json.containsKey(r'order'),
            'Required key "GradeNode[order]" is missing from JSON.');
        assert(json[r'order'] != null,
            'Required key "GradeNode[order]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GradeNode[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GradeNode[name]" has a null value in JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "GradeNode[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "GradeNode[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "GradeNode[capacity]" is missing from JSON.');
        assert(json[r'capacity'] != null,
            'Required key "GradeNode[capacity]" has a null value in JSON.');
        assert(json.containsKey(r'sections'),
            'Required key "GradeNode[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "GradeNode[sections]" has a null value in JSON.');
        return true;
      }());

      return GradeNode(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        order: mapValueOfType<int>(json, r'order')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        capacity: mapValueOfType<int>(json, r'capacity')!,
        sections: SectionNode.listFromJson(json[r'sections']),
      );
    }
    return null;
  }

  static List<GradeNode> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeNode>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeNode.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeNode> mapFromJson(dynamic json) {
    final map = <String, GradeNode>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeNode.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeNode-objects as value to a dart map
  static Map<String, List<GradeNode>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeNode>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeNode.listFromJson(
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
    'order',
    'name',
    'enrolled',
    'capacity',
    'sections',
  };
}
