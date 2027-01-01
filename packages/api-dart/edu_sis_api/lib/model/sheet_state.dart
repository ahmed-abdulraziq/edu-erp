//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SheetState {
  /// Returns a new [SheetState] instance.
  SheetState({
    required this.status,
    required this.entered,
    required this.expected,
    required this.at,
  });

  String status;

  int entered;

  int expected;

  DateTime? at;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetState &&
          other.status == status &&
          other.entered == entered &&
          other.expected == expected &&
          other.at == at;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (status.hashCode) +
      (entered.hashCode) +
      (expected.hashCode) +
      (at == null ? 0 : at!.hashCode);

  @override
  String toString() =>
      'SheetState[status=$status, entered=$entered, expected=$expected, at=$at]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'status'] = this.status;
    json[r'entered'] = this.entered;
    json[r'expected'] = this.expected;
    if (this.at != null) {
      json[r'at'] = this.at!.toUtc().toIso8601String();
    } else {
      json[r'at'] = null;
    }
    return json;
  }

  /// Returns a new [SheetState] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SheetState? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'status'),
            'Required key "SheetState[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "SheetState[status]" has a null value in JSON.');
        assert(json.containsKey(r'entered'),
            'Required key "SheetState[entered]" is missing from JSON.');
        assert(json[r'entered'] != null,
            'Required key "SheetState[entered]" has a null value in JSON.');
        assert(json.containsKey(r'expected'),
            'Required key "SheetState[expected]" is missing from JSON.');
        assert(json[r'expected'] != null,
            'Required key "SheetState[expected]" has a null value in JSON.');
        assert(json.containsKey(r'at'),
            'Required key "SheetState[at]" is missing from JSON.');
        return true;
      }());

      return SheetState(
        status: mapValueOfType<String>(json, r'status')!,
        entered: mapValueOfType<int>(json, r'entered')!,
        expected: mapValueOfType<int>(json, r'expected')!,
        at: mapDateTime(json, r'at', r''),
      );
    }
    return null;
  }

  static List<SheetState> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SheetState>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SheetState.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SheetState> mapFromJson(dynamic json) {
    final map = <String, SheetState>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SheetState.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SheetState-objects as value to a dart map
  static Map<String, List<SheetState>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SheetState>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SheetState.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
    'entered',
    'expected',
    'at',
  };
}
