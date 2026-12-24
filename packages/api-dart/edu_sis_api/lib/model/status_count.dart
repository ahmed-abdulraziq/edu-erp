//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StatusCount {
  /// Returns a new [StatusCount] instance.
  StatusCount({
    required this.status,
    required this.count,
  });

  String status;

  int count;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatusCount && other.status == status && other.count == count;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (status.hashCode) + (count.hashCode);

  @override
  String toString() => 'StatusCount[status=$status, count=$count]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'status'] = this.status;
    json[r'count'] = this.count;
    return json;
  }

  /// Returns a new [StatusCount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StatusCount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'status'),
            'Required key "StatusCount[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "StatusCount[status]" has a null value in JSON.');
        assert(json.containsKey(r'count'),
            'Required key "StatusCount[count]" is missing from JSON.');
        assert(json[r'count'] != null,
            'Required key "StatusCount[count]" has a null value in JSON.');
        return true;
      }());

      return StatusCount(
        status: mapValueOfType<String>(json, r'status')!,
        count: mapValueOfType<int>(json, r'count')!,
      );
    }
    return null;
  }

  static List<StatusCount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StatusCount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StatusCount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StatusCount> mapFromJson(dynamic json) {
    final map = <String, StatusCount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StatusCount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StatusCount-objects as value to a dart map
  static Map<String, List<StatusCount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StatusCount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StatusCount.listFromJson(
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
    'count',
  };
}
