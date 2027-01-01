//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlanOffer {
  /// Returns a new [PlanOffer] instance.
  PlanOffer({
    required this.plan,
    required this.name,
    required this.quote,
  });

  String plan;

  LocalizedText name;

  Quote quote;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanOffer &&
          other.plan == plan &&
          other.name == name &&
          other.quote == quote;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan.hashCode) + (name.hashCode) + (quote.hashCode);

  @override
  String toString() => 'PlanOffer[plan=$plan, name=$name, quote=$quote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'plan'] = this.plan;
    json[r'name'] = this.name;
    json[r'quote'] = this.quote;
    return json;
  }

  /// Returns a new [PlanOffer] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlanOffer? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "PlanOffer[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "PlanOffer[plan]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "PlanOffer[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "PlanOffer[name]" has a null value in JSON.');
        assert(json.containsKey(r'quote'),
            'Required key "PlanOffer[quote]" is missing from JSON.');
        assert(json[r'quote'] != null,
            'Required key "PlanOffer[quote]" has a null value in JSON.');
        return true;
      }());

      return PlanOffer(
        plan: mapValueOfType<String>(json, r'plan')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        quote: Quote.fromJson(json[r'quote'])!,
      );
    }
    return null;
  }

  static List<PlanOffer> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlanOffer>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlanOffer.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlanOffer> mapFromJson(dynamic json) {
    final map = <String, PlanOffer>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlanOffer.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlanOffer-objects as value to a dart map
  static Map<String, List<PlanOffer>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlanOffer>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlanOffer.listFromJson(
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
    'quote',
  };
}
