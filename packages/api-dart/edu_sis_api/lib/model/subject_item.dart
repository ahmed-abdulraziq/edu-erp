//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubjectItem {
  /// Returns a new [SubjectItem] instance.
  SubjectItem({
    required this.id,
    required this.code,
    required this.name,
  });

  String id;

  String code;

  LocalizedText name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubjectItem &&
          other.id == id &&
          other.code == code &&
          other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (code.hashCode) + (name.hashCode);

  @override
  String toString() => 'SubjectItem[id=$id, code=$code, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    return json;
  }

  /// Returns a new [SubjectItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubjectItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SubjectItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SubjectItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "SubjectItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "SubjectItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "SubjectItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SubjectItem[name]" has a null value in JSON.');
        return true;
      }());

      return SubjectItem(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
      );
    }
    return null;
  }

  static List<SubjectItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubjectItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubjectItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubjectItem> mapFromJson(dynamic json) {
    final map = <String, SubjectItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubjectItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubjectItem-objects as value to a dart map
  static Map<String, List<SubjectItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubjectItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubjectItem.listFromJson(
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
  };
}
