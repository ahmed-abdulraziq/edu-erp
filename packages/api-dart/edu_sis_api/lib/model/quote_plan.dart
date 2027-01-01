//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class QuotePlan {
  /// Returns a new [QuotePlan] instance.
  QuotePlan({
    required this.id,
    required this.name,
    required this.isDefault,
    this.installments = const [],
  });

  String id;

  LocalizedText name;

  bool isDefault;

  List<QuoteInstallment> installments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is QuotePlan &&
          other.id == id &&
          other.name == name &&
          other.isDefault == isDefault &&
          _deepEquality.equals(other.installments, installments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (name.hashCode) +
      (isDefault.hashCode) +
      (installments.hashCode);

  @override
  String toString() =>
      'QuotePlan[id=$id, name=$name, isDefault=$isDefault, installments=$installments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'name'] = this.name;
    json[r'is_default'] = this.isDefault;
    json[r'installments'] = this.installments;
    return json;
  }

  /// Returns a new [QuotePlan] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static QuotePlan? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "QuotePlan[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "QuotePlan[id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "QuotePlan[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "QuotePlan[name]" has a null value in JSON.');
        assert(json.containsKey(r'is_default'),
            'Required key "QuotePlan[is_default]" is missing from JSON.');
        assert(json[r'is_default'] != null,
            'Required key "QuotePlan[is_default]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "QuotePlan[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "QuotePlan[installments]" has a null value in JSON.');
        return true;
      }());

      return QuotePlan(
        id: mapValueOfType<String>(json, r'id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        isDefault: mapValueOfType<bool>(json, r'is_default')!,
        installments: QuoteInstallment.listFromJson(json[r'installments']),
      );
    }
    return null;
  }

  static List<QuotePlan> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <QuotePlan>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = QuotePlan.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, QuotePlan> mapFromJson(dynamic json) {
    final map = <String, QuotePlan>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = QuotePlan.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of QuotePlan-objects as value to a dart map
  static Map<String, List<QuotePlan>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<QuotePlan>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = QuotePlan.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'name',
    'is_default',
    'installments',
  };
}
