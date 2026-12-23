//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RolloverResult {
  /// Returns a new [RolloverResult] instance.
  RolloverResult({
    required this.counts,
    required this.placed,
    required this.unplaced,
    required this.approvedAt,
  });

  RolloverCounts counts;

  int placed;

  int unplaced;

  DateTime approvedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RolloverResult &&
          other.counts == counts &&
          other.placed == placed &&
          other.unplaced == unplaced &&
          other.approvedAt == approvedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (counts.hashCode) +
      (placed.hashCode) +
      (unplaced.hashCode) +
      (approvedAt.hashCode);

  @override
  String toString() =>
      'RolloverResult[counts=$counts, placed=$placed, unplaced=$unplaced, approvedAt=$approvedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'counts'] = this.counts;
    json[r'placed'] = this.placed;
    json[r'unplaced'] = this.unplaced;
    json[r'approved_at'] = this.approvedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [RolloverResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RolloverResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'counts'),
            'Required key "RolloverResult[counts]" is missing from JSON.');
        assert(json[r'counts'] != null,
            'Required key "RolloverResult[counts]" has a null value in JSON.');
        assert(json.containsKey(r'placed'),
            'Required key "RolloverResult[placed]" is missing from JSON.');
        assert(json[r'placed'] != null,
            'Required key "RolloverResult[placed]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "RolloverResult[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "RolloverResult[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'approved_at'),
            'Required key "RolloverResult[approved_at]" is missing from JSON.');
        assert(json[r'approved_at'] != null,
            'Required key "RolloverResult[approved_at]" has a null value in JSON.');
        return true;
      }());

      return RolloverResult(
        counts: RolloverCounts.fromJson(json[r'counts'])!,
        placed: mapValueOfType<int>(json, r'placed')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        approvedAt: mapDateTime(json, r'approved_at', r'')!,
      );
    }
    return null;
  }

  static List<RolloverResult> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RolloverResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RolloverResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RolloverResult> mapFromJson(dynamic json) {
    final map = <String, RolloverResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RolloverResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RolloverResult-objects as value to a dart map
  static Map<String, List<RolloverResult>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RolloverResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RolloverResult.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'counts',
    'placed',
    'unplaced',
    'approved_at',
  };
}
