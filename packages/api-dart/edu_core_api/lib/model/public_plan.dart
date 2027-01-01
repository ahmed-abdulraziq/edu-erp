//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PublicPlan {
  /// Returns a new [PublicPlan] instance.
  PublicPlan({
    required this.plan,
    required this.name,
    required this.net,
    required this.minimum,
    this.features = const [],
  });

  String plan;

  LocalizedText name;

  double net;

  double minimum;

  List<PublicFeature> features;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PublicPlan &&
          other.plan == plan &&
          other.name == name &&
          other.net == net &&
          other.minimum == minimum &&
          _deepEquality.equals(other.features, features);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan.hashCode) +
      (name.hashCode) +
      (net.hashCode) +
      (minimum.hashCode) +
      (features.hashCode);

  @override
  String toString() =>
      'PublicPlan[plan=$plan, name=$name, net=$net, minimum=$minimum, features=$features]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'plan'] = this.plan;
    json[r'name'] = this.name;
    json[r'net'] = this.net;
    json[r'minimum'] = this.minimum;
    json[r'features'] = this.features;
    return json;
  }

  /// Returns a new [PublicPlan] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PublicPlan? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "PublicPlan[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "PublicPlan[plan]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PublicPlan[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PublicPlan[name]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "PublicPlan[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "PublicPlan[net]" has a null value in JSON.');
        assert(json.containsKey(r'minimum'),
            'Required key "PublicPlan[minimum]" is missing from JSON.');
        assert(json[r'minimum'] != null,
            'Required key "PublicPlan[minimum]" has a null value in JSON.');
        assert(json.containsKey(r'features'),
            'Required key "PublicPlan[features]" is missing from JSON.');
        assert(json[r'features'] != null,
            'Required key "PublicPlan[features]" has a null value in JSON.');
        return true;
      }());

      return PublicPlan(
        plan: mapValueOfType<String>(json, r'plan')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        net: mapValueOfType<double>(json, r'net')!,
        minimum: mapValueOfType<double>(json, r'minimum')!,
        features: PublicFeature.listFromJson(json[r'features']),
      );
    }
    return null;
  }

  static List<PublicPlan> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PublicPlan>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PublicPlan.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PublicPlan> mapFromJson(dynamic json) {
    final map = <String, PublicPlan>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PublicPlan.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PublicPlan-objects as value to a dart map
  static Map<String, List<PublicPlan>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PublicPlan>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PublicPlan.listFromJson(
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
    'name',
    'net',
    'minimum',
    'features',
  };
}
