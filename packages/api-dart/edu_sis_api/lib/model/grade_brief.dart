//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeBrief {
  /// Returns a new [GradeBrief] instance.
  GradeBrief({
    required this.id,
    required this.code,
    required this.order,
    required this.name,
  });

  String id;

  String code;

  int order;

  LocalizedText name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeBrief &&
          other.id == id &&
          other.code == code &&
          other.order == order &&
          other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (code.hashCode) + (order.hashCode) + (name.hashCode);

  @override
  String toString() =>
      'GradeBrief[id=$id, code=$code, order=$order, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'order'] = this.order;
    json[r'name'] = this.name;
    return json;
  }

  /// Returns a new [GradeBrief] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeBrief? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "GradeBrief[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "GradeBrief[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "GradeBrief[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "GradeBrief[code]" has a null value in JSON.');
        assert(json.containsKey(r'order'),
            'Required key "GradeBrief[order]" is missing from JSON.');
        assert(json[r'order'] != null,
            'Required key "GradeBrief[order]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GradeBrief[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GradeBrief[name]" has a null value in JSON.');
        return true;
      }());

      return GradeBrief(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        order: mapValueOfType<int>(json, r'order')!,
        name: LocalizedText.fromJson(json[r'name'])!,
      );
    }
    return null;
  }

  static List<GradeBrief> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeBrief>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeBrief.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeBrief> mapFromJson(dynamic json) {
    final map = <String, GradeBrief>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeBrief.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeBrief-objects as value to a dart map
  static Map<String, List<GradeBrief>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeBrief>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeBrief.listFromJson(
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
  };
}
