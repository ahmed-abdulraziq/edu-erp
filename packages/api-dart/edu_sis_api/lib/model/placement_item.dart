//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlacementItem {
  /// Returns a new [PlacementItem] instance.
  PlacementItem({
    required this.studentId,
    required this.sectionId,
  });

  String? studentId;

  String? sectionId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlacementItem &&
          other.studentId == studentId &&
          other.sectionId == sectionId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId == null ? 0 : studentId!.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode);

  @override
  String toString() =>
      'PlacementItem[studentId=$studentId, sectionId=$sectionId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    return json;
  }

  /// Returns a new [PlacementItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlacementItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "PlacementItem[student_id]" is missing from JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "PlacementItem[section_id]" is missing from JSON.');
        return true;
      }());

      return PlacementItem(
        studentId: mapValueOfType<String>(json, r'student_id'),
        sectionId: mapValueOfType<String>(json, r'section_id'),
      );
    }
    return null;
  }

  static List<PlacementItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlacementItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlacementItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlacementItem> mapFromJson(dynamic json) {
    final map = <String, PlacementItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlacementItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlacementItem-objects as value to a dart map
  static Map<String, List<PlacementItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlacementItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlacementItem.listFromJson(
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
    'section_id',
  };
}
