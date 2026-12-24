//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeSetupUpdate {
  /// Returns a new [FeeSetupUpdate] instance.
  FeeSetupUpdate({
    required this.version,
    required this.approve,
    required this.options,
    this.items = const [],
    this.grades = const [],
    this.discountTypes = const [],
    this.plans = const [],
    this.confirmRaise = false,
  });

  int version;

  bool approve;

  FeeOptions? options;

  List<FeeItem>? items;

  List<GradeFees>? grades;

  List<DiscountType>? discountTypes;

  List<InstallmentPlan>? plans;

  bool confirmRaise;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeeSetupUpdate &&
          other.version == version &&
          other.approve == approve &&
          other.options == options &&
          _deepEquality.equals(other.items, items) &&
          _deepEquality.equals(other.grades, grades) &&
          _deepEquality.equals(other.discountTypes, discountTypes) &&
          _deepEquality.equals(other.plans, plans) &&
          other.confirmRaise == confirmRaise;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version.hashCode) +
      (approve.hashCode) +
      (options == null ? 0 : options!.hashCode) +
      (items == null ? 0 : items!.hashCode) +
      (grades == null ? 0 : grades!.hashCode) +
      (discountTypes == null ? 0 : discountTypes!.hashCode) +
      (plans == null ? 0 : plans!.hashCode) +
      (confirmRaise.hashCode);

  @override
  String toString() =>
      'FeeSetupUpdate[version=$version, approve=$approve, options=$options, items=$items, grades=$grades, discountTypes=$discountTypes, plans=$plans, confirmRaise=$confirmRaise]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'version'] = this.version;
    json[r'approve'] = this.approve;
    if (this.options != null) {
      json[r'options'] = this.options;
    } else {
      json[r'options'] = null;
    }
    if (this.items != null) {
      json[r'items'] = this.items;
    } else {
      json[r'items'] = null;
    }
    if (this.grades != null) {
      json[r'grades'] = this.grades;
    } else {
      json[r'grades'] = null;
    }
    if (this.discountTypes != null) {
      json[r'discount_types'] = this.discountTypes;
    } else {
      json[r'discount_types'] = null;
    }
    if (this.plans != null) {
      json[r'plans'] = this.plans;
    } else {
      json[r'plans'] = null;
    }
    json[r'confirm_raise'] = this.confirmRaise;
    return json;
  }

  /// Returns a new [FeeSetupUpdate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeSetupUpdate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "FeeSetupUpdate[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "FeeSetupUpdate[version]" has a null value in JSON.');
        assert(json.containsKey(r'approve'),
            'Required key "FeeSetupUpdate[approve]" is missing from JSON.');
        assert(json[r'approve'] != null,
            'Required key "FeeSetupUpdate[approve]" has a null value in JSON.');
        assert(json.containsKey(r'options'),
            'Required key "FeeSetupUpdate[options]" is missing from JSON.');
        assert(json.containsKey(r'items'),
            'Required key "FeeSetupUpdate[items]" is missing from JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "FeeSetupUpdate[grades]" is missing from JSON.');
        assert(json.containsKey(r'discount_types'),
            'Required key "FeeSetupUpdate[discount_types]" is missing from JSON.');
        assert(json.containsKey(r'plans'),
            'Required key "FeeSetupUpdate[plans]" is missing from JSON.');
        return true;
      }());

      return FeeSetupUpdate(
        version: mapValueOfType<int>(json, r'version')!,
        approve: mapValueOfType<bool>(json, r'approve')!,
        options: FeeOptions.fromJson(json[r'options']),
        items: FeeItem.listFromJson(json[r'items']),
        grades: GradeFees.listFromJson(json[r'grades']),
        discountTypes: DiscountType.listFromJson(json[r'discount_types']),
        plans: InstallmentPlan.listFromJson(json[r'plans']),
        confirmRaise: mapValueOfType<bool>(json, r'confirm_raise') ?? false,
      );
    }
    return null;
  }

  static List<FeeSetupUpdate> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FeeSetupUpdate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeSetupUpdate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeSetupUpdate> mapFromJson(dynamic json) {
    final map = <String, FeeSetupUpdate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeSetupUpdate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeSetupUpdate-objects as value to a dart map
  static Map<String, List<FeeSetupUpdate>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FeeSetupUpdate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeSetupUpdate.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'approve',
    'options',
    'items',
    'grades',
    'discount_types',
    'plans',
  };
}
