//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyTill {
  /// Returns a new [MyTill] instance.
  MyTill({
    required this.open,
  });

  Till? open;

  @override
  bool operator ==(Object other) =>
      identical(this, other) || other is MyTill && other.open == open;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (open == null ? 0 : open!.hashCode);

  @override
  String toString() => 'MyTill[open=$open]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.open != null) {
      json[r'open'] = this.open;
    } else {
      json[r'open'] = null;
    }
    return json;
  }

  /// Returns a new [MyTill] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyTill? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'open'),
            'Required key "MyTill[open]" is missing from JSON.');
        return true;
      }());

      return MyTill(
        open: Till.fromJson(json[r'open']),
      );
    }
    return null;
  }

  static List<MyTill> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyTill>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyTill.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyTill> mapFromJson(dynamic json) {
    final map = <String, MyTill>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyTill.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyTill-objects as value to a dart map
  static Map<String, List<MyTill>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyTill>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyTill.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'open',
  };
}
