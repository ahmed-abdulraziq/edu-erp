//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SheetItem {
  /// Returns a new [SheetItem] instance.
  SheetItem({
    required this.itemId,
    required this.part_,
    required this.component,
    required this.name,
    required this.max,
  });

  String itemId;

  String part_;

  String component;

  LocalizedText name;

  double? max;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetItem &&
          other.itemId == itemId &&
          other.part_ == part_ &&
          other.component == component &&
          other.name == name &&
          other.max == max;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (itemId.hashCode) +
      (part_.hashCode) +
      (component.hashCode) +
      (name.hashCode) +
      (max == null ? 0 : max!.hashCode);

  @override
  String toString() =>
      'SheetItem[itemId=$itemId, part_=$part_, component=$component, name=$name, max=$max]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'item_id'] = this.itemId;
    json[r'part'] = this.part_;
    json[r'component'] = this.component;
    json[r'name'] = this.name;
    if (this.max != null) {
      json[r'max'] = this.max;
    } else {
      json[r'max'] = null;
    }
    return json;
  }

  /// Returns a new [SheetItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SheetItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'item_id'),
            'Required key "SheetItem[item_id]" is missing from JSON.');
        assert(json[r'item_id'] != null,
            'Required key "SheetItem[item_id]" has a null value in JSON.');
        assert(json.containsKey(r'part'),
            'Required key "SheetItem[part]" is missing from JSON.');
        assert(json[r'part'] != null,
            'Required key "SheetItem[part]" has a null value in JSON.');
        assert(json.containsKey(r'component'),
            'Required key "SheetItem[component]" is missing from JSON.');
        assert(json[r'component'] != null,
            'Required key "SheetItem[component]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "SheetItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SheetItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'max'),
            'Required key "SheetItem[max]" is missing from JSON.');
        return true;
      }());

      return SheetItem(
        itemId: mapValueOfType<String>(json, r'item_id')!,
        part_: mapValueOfType<String>(json, r'part')!,
        component: mapValueOfType<String>(json, r'component')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        max: mapValueOfType<double>(json, r'max'),
      );
    }
    return null;
  }

  static List<SheetItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SheetItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SheetItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SheetItem> mapFromJson(dynamic json) {
    final map = <String, SheetItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SheetItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SheetItem-objects as value to a dart map
  static Map<String, List<SheetItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SheetItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SheetItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'item_id',
    'part',
    'component',
    'name',
    'max',
  };
}
