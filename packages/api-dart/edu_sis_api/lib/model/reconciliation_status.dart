//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReconciliationStatus {
  /// Returns a new [ReconciliationStatus] instance.
  ReconciliationStatus({
    required this.last,
    this.days = const [],
  });

  ReconciliationRun? last;

  List<GatewayDay> days;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReconciliationStatus &&
          other.last == last &&
          _deepEquality.equals(other.days, days);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (last == null ? 0 : last!.hashCode) + (days.hashCode);

  @override
  String toString() => 'ReconciliationStatus[last=$last, days=$days]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.last != null) {
      json[r'last'] = this.last;
    } else {
      json[r'last'] = null;
    }
    json[r'days'] = this.days;
    return json;
  }

  /// Returns a new [ReconciliationStatus] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReconciliationStatus? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'last'),
            'Required key "ReconciliationStatus[last]" is missing from JSON.');
        assert(json.containsKey(r'days'),
            'Required key "ReconciliationStatus[days]" is missing from JSON.');
        assert(json[r'days'] != null,
            'Required key "ReconciliationStatus[days]" has a null value in JSON.');
        return true;
      }());

      return ReconciliationStatus(
        last: ReconciliationRun.fromJson(json[r'last']),
        days: GatewayDay.listFromJson(json[r'days']),
      );
    }
    return null;
  }

  static List<ReconciliationStatus> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReconciliationStatus>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReconciliationStatus.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReconciliationStatus> mapFromJson(dynamic json) {
    final map = <String, ReconciliationStatus>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReconciliationStatus.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReconciliationStatus-objects as value to a dart map
  static Map<String, List<ReconciliationStatus>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReconciliationStatus>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReconciliationStatus.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'last',
    'days',
  };
}
