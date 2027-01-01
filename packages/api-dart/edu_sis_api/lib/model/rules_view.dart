//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RulesView {
  /// Returns a new [RulesView] instance.
  RulesView({
    required this.basis,
    required this.scale,
    required this.hasAverage,
    required this.passMark,
    required this.finalMinPercent,
    required this.attendancePeriods,
    required this.conductPeriods,
  });

  String basis;

  String scale;

  bool hasAverage;

  int passMark;

  int finalMinPercent;

  int attendancePeriods;

  int conductPeriods;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RulesView &&
          other.basis == basis &&
          other.scale == scale &&
          other.hasAverage == hasAverage &&
          other.passMark == passMark &&
          other.finalMinPercent == finalMinPercent &&
          other.attendancePeriods == attendancePeriods &&
          other.conductPeriods == conductPeriods;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (basis.hashCode) +
      (scale.hashCode) +
      (hasAverage.hashCode) +
      (passMark.hashCode) +
      (finalMinPercent.hashCode) +
      (attendancePeriods.hashCode) +
      (conductPeriods.hashCode);

  @override
  String toString() =>
      'RulesView[basis=$basis, scale=$scale, hasAverage=$hasAverage, passMark=$passMark, finalMinPercent=$finalMinPercent, attendancePeriods=$attendancePeriods, conductPeriods=$conductPeriods]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'basis'] = this.basis;
    json[r'scale'] = this.scale;
    json[r'has_average'] = this.hasAverage;
    json[r'pass_mark'] = this.passMark;
    json[r'final_min_percent'] = this.finalMinPercent;
    json[r'attendance_periods'] = this.attendancePeriods;
    json[r'conduct_periods'] = this.conductPeriods;
    return json;
  }

  /// Returns a new [RulesView] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RulesView? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'basis'),
            'Required key "RulesView[basis]" is missing from JSON.');
        assert(json[r'basis'] != null,
            'Required key "RulesView[basis]" has a null value in JSON.');
        assert(json.containsKey(r'scale'),
            'Required key "RulesView[scale]" is missing from JSON.');
        assert(json[r'scale'] != null,
            'Required key "RulesView[scale]" has a null value in JSON.');
        assert(json.containsKey(r'has_average'),
            'Required key "RulesView[has_average]" is missing from JSON.');
        assert(json[r'has_average'] != null,
            'Required key "RulesView[has_average]" has a null value in JSON.');
        assert(json.containsKey(r'pass_mark'),
            'Required key "RulesView[pass_mark]" is missing from JSON.');
        assert(json[r'pass_mark'] != null,
            'Required key "RulesView[pass_mark]" has a null value in JSON.');
        assert(json.containsKey(r'final_min_percent'),
            'Required key "RulesView[final_min_percent]" is missing from JSON.');
        assert(json[r'final_min_percent'] != null,
            'Required key "RulesView[final_min_percent]" has a null value in JSON.');
        assert(json.containsKey(r'attendance_periods'),
            'Required key "RulesView[attendance_periods]" is missing from JSON.');
        assert(json[r'attendance_periods'] != null,
            'Required key "RulesView[attendance_periods]" has a null value in JSON.');
        assert(json.containsKey(r'conduct_periods'),
            'Required key "RulesView[conduct_periods]" is missing from JSON.');
        assert(json[r'conduct_periods'] != null,
            'Required key "RulesView[conduct_periods]" has a null value in JSON.');
        return true;
      }());

      return RulesView(
        basis: mapValueOfType<String>(json, r'basis')!,
        scale: mapValueOfType<String>(json, r'scale')!,
        hasAverage: mapValueOfType<bool>(json, r'has_average')!,
        passMark: mapValueOfType<int>(json, r'pass_mark')!,
        finalMinPercent: mapValueOfType<int>(json, r'final_min_percent')!,
        attendancePeriods: mapValueOfType<int>(json, r'attendance_periods')!,
        conductPeriods: mapValueOfType<int>(json, r'conduct_periods')!,
      );
    }
    return null;
  }

  static List<RulesView> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RulesView>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RulesView.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RulesView> mapFromJson(dynamic json) {
    final map = <String, RulesView>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RulesView.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RulesView-objects as value to a dart map
  static Map<String, List<RulesView>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RulesView>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RulesView.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'basis',
    'scale',
    'has_average',
    'pass_mark',
    'final_min_percent',
    'attendance_periods',
    'conduct_periods',
  };
}
