//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TrialStarted {
  /// Returns a new [TrialStarted] instance.
  TrialStarted({
    required this.subscriptionId,
    required this.plan,
    required this.periodEnd,
    this.features = const [],
  });

  String subscriptionId;

  String plan;

  DateTime periodEnd;

  List<String> features;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TrialStarted &&
          other.subscriptionId == subscriptionId &&
          other.plan == plan &&
          other.periodEnd == periodEnd &&
          _deepEquality.equals(other.features, features);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (subscriptionId.hashCode) +
      (plan.hashCode) +
      (periodEnd.hashCode) +
      (features.hashCode);

  @override
  String toString() =>
      'TrialStarted[subscriptionId=$subscriptionId, plan=$plan, periodEnd=$periodEnd, features=$features]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'subscription_id'] = this.subscriptionId;
    json[r'plan'] = this.plan;
    json[r'period_end'] = _dateFormatter.format(this.periodEnd);
    json[r'features'] = this.features;
    return json;
  }

  /// Returns a new [TrialStarted] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TrialStarted? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'subscription_id'),
            'Required key "TrialStarted[subscription_id]" is missing from JSON.');
        assert(json[r'subscription_id'] != null,
            'Required key "TrialStarted[subscription_id]" has a null value in JSON.');
        assert(json.containsKey(r'plan'),
            'Required key "TrialStarted[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "TrialStarted[plan]" has a null value in JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "TrialStarted[period_end]" is missing from JSON.');
        assert(json[r'period_end'] != null,
            'Required key "TrialStarted[period_end]" has a null value in JSON.');
        assert(json.containsKey(r'features'),
            'Required key "TrialStarted[features]" is missing from JSON.');
        assert(json[r'features'] != null,
            'Required key "TrialStarted[features]" has a null value in JSON.');
        return true;
      }());

      return TrialStarted(
        subscriptionId: mapValueOfType<String>(json, r'subscription_id')!,
        plan: mapValueOfType<String>(json, r'plan')!,
        periodEnd: mapDateTime(json, r'period_end', r'')!,
        features: json[r'features'] is Iterable
            ? (json[r'features'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<TrialStarted> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TrialStarted>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TrialStarted.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TrialStarted> mapFromJson(dynamic json) {
    final map = <String, TrialStarted>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TrialStarted.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TrialStarted-objects as value to a dart map
  static Map<String, List<TrialStarted>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TrialStarted>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TrialStarted.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'subscription_id',
    'plan',
    'period_end',
    'features',
  };
}
