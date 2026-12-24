//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyStep {
  /// Returns a new [MyStep] instance.
  MyStep({
    required this.kind,
    required this.message,
    required this.at,
  });

  String kind;

  String? message;

  DateTime at;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyStep &&
          other.kind == kind &&
          other.message == message &&
          other.at == at;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (message == null ? 0 : message!.hashCode) +
      (at.hashCode);

  @override
  String toString() => 'MyStep[kind=$kind, message=$message, at=$at]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    if (this.message != null) {
      json[r'message'] = this.message;
    } else {
      json[r'message'] = null;
    }
    json[r'at'] = this.at.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [MyStep] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyStep? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "MyStep[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "MyStep[kind]" has a null value in JSON.');
        assert(json.containsKey(r'message'),
            'Required key "MyStep[message]" is missing from JSON.');
        assert(json.containsKey(r'at'),
            'Required key "MyStep[at]" is missing from JSON.');
        assert(json[r'at'] != null,
            'Required key "MyStep[at]" has a null value in JSON.');
        return true;
      }());

      return MyStep(
        kind: mapValueOfType<String>(json, r'kind')!,
        message: mapValueOfType<String>(json, r'message'),
        at: mapDateTime(json, r'at', r'')!,
      );
    }
    return null;
  }

  static List<MyStep> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyStep>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyStep.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyStep> mapFromJson(dynamic json) {
    final map = <String, MyStep>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyStep.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyStep-objects as value to a dart map
  static Map<String, List<MyStep>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyStep>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyStep.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'message',
    'at',
  };
}
