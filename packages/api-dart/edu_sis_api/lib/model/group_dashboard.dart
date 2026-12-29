//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupDashboard {
  /// Returns a new [GroupDashboard] instance.
  GroupDashboard({
    required this.day,
    required this.asOf,
    this.schools = const [],
    required this.totals,
    this.stages = const [],
    this.installments = const [],
  });

  DateTime? day;

  DateTime? asOf;

  List<GroupSchoolDay> schools;

  GroupFigures totals;

  List<GroupStage> stages;

  List<GroupInstallment> installments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupDashboard &&
          other.day == day &&
          other.asOf == asOf &&
          _deepEquality.equals(other.schools, schools) &&
          other.totals == totals &&
          _deepEquality.equals(other.stages, stages) &&
          _deepEquality.equals(other.installments, installments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (day == null ? 0 : day!.hashCode) +
      (asOf == null ? 0 : asOf!.hashCode) +
      (schools.hashCode) +
      (totals.hashCode) +
      (stages.hashCode) +
      (installments.hashCode);

  @override
  String toString() =>
      'GroupDashboard[day=$day, asOf=$asOf, schools=$schools, totals=$totals, stages=$stages, installments=$installments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.day != null) {
      json[r'day'] = _dateFormatter.format(this.day!);
    } else {
      json[r'day'] = null;
    }
    if (this.asOf != null) {
      json[r'as_of'] = this.asOf!.toUtc().toIso8601String();
    } else {
      json[r'as_of'] = null;
    }
    json[r'schools'] = this.schools;
    json[r'totals'] = this.totals;
    json[r'stages'] = this.stages;
    json[r'installments'] = this.installments;
    return json;
  }

  /// Returns a new [GroupDashboard] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupDashboard? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'day'),
            'Required key "GroupDashboard[day]" is missing from JSON.');
        assert(json.containsKey(r'as_of'),
            'Required key "GroupDashboard[as_of]" is missing from JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "GroupDashboard[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "GroupDashboard[schools]" has a null value in JSON.');
        assert(json.containsKey(r'totals'),
            'Required key "GroupDashboard[totals]" is missing from JSON.');
        assert(json[r'totals'] != null,
            'Required key "GroupDashboard[totals]" has a null value in JSON.');
        assert(json.containsKey(r'stages'),
            'Required key "GroupDashboard[stages]" is missing from JSON.');
        assert(json[r'stages'] != null,
            'Required key "GroupDashboard[stages]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "GroupDashboard[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "GroupDashboard[installments]" has a null value in JSON.');
        return true;
      }());

      return GroupDashboard(
        day: mapDateTime(json, r'day', r''),
        asOf: mapDateTime(json, r'as_of', r''),
        schools: GroupSchoolDay.listFromJson(json[r'schools']),
        totals: GroupFigures.fromJson(json[r'totals'])!,
        stages: GroupStage.listFromJson(json[r'stages']),
        installments: GroupInstallment.listFromJson(json[r'installments']),
      );
    }
    return null;
  }

  static List<GroupDashboard> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupDashboard>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupDashboard.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupDashboard> mapFromJson(dynamic json) {
    final map = <String, GroupDashboard>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupDashboard.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupDashboard-objects as value to a dart map
  static Map<String, List<GroupDashboard>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupDashboard>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupDashboard.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'day',
    'as_of',
    'schools',
    'totals',
    'stages',
    'installments',
  };
}
