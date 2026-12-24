//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverCounts {
  /// Returns a new [RolloverCounts] instance.
  RolloverCounts({
    required this.promoted,
    required this.repeated,
    required this.graduated,
    required this.leaving,
    required this.undecided,
  });

  int promoted;

  int repeated;

  int graduated;

  int leaving;

  int undecided;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverCounts &&
          other.promoted == promoted &&
          other.repeated == repeated &&
          other.graduated == graduated &&
          other.leaving == leaving &&
          other.undecided == undecided;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (promoted.hashCode) +
      (repeated.hashCode) +
      (graduated.hashCode) +
      (leaving.hashCode) +
      (undecided.hashCode);

  @override
  String toString() =>
      'RolloverCounts[promoted=$promoted, repeated=$repeated, graduated=$graduated, leaving=$leaving, undecided=$undecided]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'promoted'] = this.promoted;
    json[r'repeated'] = this.repeated;
    json[r'graduated'] = this.graduated;
    json[r'leaving'] = this.leaving;
    json[r'undecided'] = this.undecided;
    return json;
  }

  /// Returns a new [RolloverCounts] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverCounts? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'promoted'),
            'Required key "RolloverCounts[promoted]" is missing from JSON.');
        assert(json[r'promoted'] != null,
            'Required key "RolloverCounts[promoted]" has a null value in JSON.');
        assert(json.containsKey(r'repeated'),
            'Required key "RolloverCounts[repeated]" is missing from JSON.');
        assert(json[r'repeated'] != null,
            'Required key "RolloverCounts[repeated]" has a null value in JSON.');
        assert(json.containsKey(r'graduated'),
            'Required key "RolloverCounts[graduated]" is missing from JSON.');
        assert(json[r'graduated'] != null,
            'Required key "RolloverCounts[graduated]" has a null value in JSON.');
        assert(json.containsKey(r'leaving'),
            'Required key "RolloverCounts[leaving]" is missing from JSON.');
        assert(json[r'leaving'] != null,
            'Required key "RolloverCounts[leaving]" has a null value in JSON.');
        assert(json.containsKey(r'undecided'),
            'Required key "RolloverCounts[undecided]" is missing from JSON.');
        assert(json[r'undecided'] != null,
            'Required key "RolloverCounts[undecided]" has a null value in JSON.');
        return true;
      }());

      return RolloverCounts(
        promoted: mapValueOfType<int>(json, r'promoted')!,
        repeated: mapValueOfType<int>(json, r'repeated')!,
        graduated: mapValueOfType<int>(json, r'graduated')!,
        leaving: mapValueOfType<int>(json, r'leaving')!,
        undecided: mapValueOfType<int>(json, r'undecided')!,
      );
    }
    return null;
  }

  static List<RolloverCounts> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverCounts>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverCounts.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverCounts> mapFromJson(dynamic json) {
    final map = <String, RolloverCounts>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverCounts.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverCounts-objects as value to a dart map
  static Map<String, List<RolloverCounts>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverCounts>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverCounts.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'promoted',
    'repeated',
    'graduated',
    'leaving',
    'undecided',
  };
}
