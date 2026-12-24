//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RequiredDocument {
  /// Returns a new [RequiredDocument] instance.
  RequiredDocument({
    required this.id,
    required this.name,
    required this.fromOrder,
    required this.toOrder,
    required this.isRequired,
  });

  String id;

  LocalizedText name;

  int fromOrder;

  int toOrder;

  bool isRequired;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RequiredDocument &&
          other.id == id &&
          other.name == name &&
          other.fromOrder == fromOrder &&
          other.toOrder == toOrder &&
          other.isRequired == isRequired;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (name.hashCode) +
      (fromOrder.hashCode) +
      (toOrder.hashCode) +
      (isRequired.hashCode);

  @override
  String toString() =>
      'RequiredDocument[id=$id, name=$name, fromOrder=$fromOrder, toOrder=$toOrder, isRequired=$isRequired]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    json[r'from_order'] = this.fromOrder;
    json[r'to_order'] = this.toOrder;
    json[r'is_required'] = this.isRequired;
    return json;
  }

  /// Returns a new [RequiredDocument] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RequiredDocument? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "RequiredDocument[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "RequiredDocument[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "RequiredDocument[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "RequiredDocument[name]" has a null value in JSON.');
        assert(json.containsKey(r'from_order'),
            'Required key "RequiredDocument[from_order]" is missing from JSON.');
        assert(json[r'from_order'] != null,
            'Required key "RequiredDocument[from_order]" has a null value in JSON.');
        assert(json.containsKey(r'to_order'),
            'Required key "RequiredDocument[to_order]" is missing from JSON.');
        assert(json[r'to_order'] != null,
            'Required key "RequiredDocument[to_order]" has a null value in JSON.');
        assert(json.containsKey(r'is_required'),
            'Required key "RequiredDocument[is_required]" is missing from JSON.');
        assert(json[r'is_required'] != null,
            'Required key "RequiredDocument[is_required]" has a null value in JSON.');
        return true;
      }());

      return RequiredDocument(
        id: mapValueOfType<String>(json, r'id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        fromOrder: mapValueOfType<int>(json, r'from_order')!,
        toOrder: mapValueOfType<int>(json, r'to_order')!,
        isRequired: mapValueOfType<bool>(json, r'is_required')!,
      );
    }
    return null;
  }

  static List<RequiredDocument> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RequiredDocument>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RequiredDocument.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RequiredDocument> mapFromJson(dynamic json) {
    final map = <String, RequiredDocument>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RequiredDocument.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RequiredDocument-objects as value to a dart map
  static Map<String, List<RequiredDocument>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RequiredDocument>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RequiredDocument.listFromJson(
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
    'name',
    'from_order',
    'to_order',
    'is_required',
  };
}
