//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CampusSignatory {
  /// Returns a new [CampusSignatory] instance.
  CampusSignatory({
    required this.campusId,
    required this.campus,
    required this.name,
    required this.title,
  });

  String campusId;

  LocalizedText campus;

  LocalizedText? name;

  LocalizedText? title;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CampusSignatory &&
          other.campusId == campusId &&
          other.campus == campus &&
          other.name == name &&
          other.title == title;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (campusId.hashCode) +
      (campus.hashCode) +
      (name == null ? 0 : name!.hashCode) +
      (title == null ? 0 : title!.hashCode);

  @override
  String toString() =>
      'CampusSignatory[campusId=$campusId, campus=$campus, name=$name, title=$title]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'campus_id'] = this.campusId;
    json[r'campus'] = this.campus;
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    return json;
  }

  /// Returns a new [CampusSignatory] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CampusSignatory? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'campus_id'),
            'Required key "CampusSignatory[campus_id]" is missing from JSON.');
        assert(json[r'campus_id'] != null,
            'Required key "CampusSignatory[campus_id]" has a null value in JSON.');
        assert(json.containsKey(r'campus'),
            'Required key "CampusSignatory[campus]" is missing from JSON.');
        assert(json[r'campus'] != null,
            'Required key "CampusSignatory[campus]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "CampusSignatory[name]" is missing from JSON.');
        assert(json.containsKey(r'title'),
            'Required key "CampusSignatory[title]" is missing from JSON.');
        return true;
      }());

      return CampusSignatory(
        campusId: mapValueOfType<String>(json, r'campus_id')!,
        campus: LocalizedText.fromJson(json[r'campus'])!,
        name: LocalizedText.fromJson(json[r'name']),
        title: LocalizedText.fromJson(json[r'title']),
      );
    }
    return null;
  }

  static List<CampusSignatory> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CampusSignatory>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CampusSignatory.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CampusSignatory> mapFromJson(dynamic json) {
    final map = <String, CampusSignatory>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CampusSignatory.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CampusSignatory-objects as value to a dart map
  static Map<String, List<CampusSignatory>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CampusSignatory>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CampusSignatory.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'campus_id',
    'campus',
    'name',
    'title',
  };
}
