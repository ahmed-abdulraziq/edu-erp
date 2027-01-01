//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CloseTillRequest {
  /// Returns a new [CloseTillRequest] instance.
  CloseTillRequest({
    required this.countedCash,
    required this.note,
  });

  double? countedCash;

  String? note;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CloseTillRequest &&
          other.countedCash == countedCash &&
          other.note == note;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (countedCash == null ? 0 : countedCash!.hashCode) +
      (note == null ? 0 : note!.hashCode);

  @override
  String toString() => 'CloseTillRequest[countedCash=$countedCash, note=$note]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.countedCash != null) {
      json[r'counted_cash'] = this.countedCash;
    } else {
      json[r'counted_cash'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    return json;
  }

  /// Returns a new [CloseTillRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CloseTillRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'counted_cash'),
            'Required key "CloseTillRequest[counted_cash]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "CloseTillRequest[note]" is missing from JSON.');
        return true;
      }());

      return CloseTillRequest(
        countedCash: mapValueOfType<double>(json, r'counted_cash'),
        note: mapValueOfType<String>(json, r'note'),
      );
    }
    return null;
  }

  static List<CloseTillRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CloseTillRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CloseTillRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CloseTillRequest> mapFromJson(dynamic json) {
    final map = <String, CloseTillRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CloseTillRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CloseTillRequest-objects as value to a dart map
  static Map<String, List<CloseTillRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CloseTillRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CloseTillRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'counted_cash',
    'note',
  };
}
