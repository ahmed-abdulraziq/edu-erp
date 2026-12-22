//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolSubscription {
  /// Returns a new [SchoolSubscription] instance.
  SchoolSubscription({
    required this.plan,
    required this.planName,
    required this.state,
    required this.periodEnd,
  });

  String plan;

  LocalizedText planName;

  String state;

  DateTime periodEnd;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolSubscription &&
          other.plan == plan &&
          other.planName == planName &&
          other.state == state &&
          other.periodEnd == periodEnd;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan.hashCode) +
      (planName.hashCode) +
      (state.hashCode) +
      (periodEnd.hashCode);

  @override
  String toString() =>
      'SchoolSubscription[plan=$plan, planName=$planName, state=$state, periodEnd=$periodEnd]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'plan'] = this.plan;
    json[r'plan_name'] = this.planName;
    json[r'state'] = this.state;
    json[r'period_end'] = _dateFormatter.format(this.periodEnd);
    return json;
  }

  /// Returns a new [SchoolSubscription] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolSubscription? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "SchoolSubscription[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "SchoolSubscription[plan]" has a null value in JSON.');
        assert(json.containsKey(r'plan_name'),
            'Required key "SchoolSubscription[plan_name]" is missing from JSON.');
        assert(json[r'plan_name'] != null,
            'Required key "SchoolSubscription[plan_name]" has a null value in JSON.');
        assert(json.containsKey(r'state'),
            'Required key "SchoolSubscription[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "SchoolSubscription[state]" has a null value in JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "SchoolSubscription[period_end]" is missing from JSON.');
        assert(json[r'period_end'] != null,
            'Required key "SchoolSubscription[period_end]" has a null value in JSON.');
        return true;
      }());

      return SchoolSubscription(
        plan: mapValueOfType<String>(json, r'plan')!,
        planName: LocalizedText.fromJson(json[r'plan_name'])!,
        state: mapValueOfType<String>(json, r'state')!,
        periodEnd: mapDateTime(json, r'period_end', r'')!,
      );
    }
    return null;
  }

  static List<SchoolSubscription> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolSubscription>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolSubscription.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolSubscription> mapFromJson(dynamic json) {
    final map = <String, SchoolSubscription>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolSubscription.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolSubscription-objects as value to a dart map
  static Map<String, List<SchoolSubscription>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolSubscription>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolSubscription.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan',
    'plan_name',
    'state',
    'period_end',
  };
}
