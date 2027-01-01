//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InstallmentPlan {
  /// Returns a new [InstallmentPlan] instance.
  InstallmentPlan({
    required this.id,
    required this.code,
    required this.name,
    required this.isDefault,
    this.installments = const [],
  });

  String? id;

  String code;

  LocalizedText name;

  bool isDefault;

  List<PlanInstallment> installments;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InstallmentPlan &&
          other.id == id &&
          other.code == code &&
          other.name == name &&
          other.isDefault == isDefault &&
          _deepEquality.equals(other.installments, installments);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id == null ? 0 : id!.hashCode) +
      (code.hashCode) +
      (name.hashCode) +
      (isDefault.hashCode) +
      (installments.hashCode);

  @override
  String toString() =>
      'InstallmentPlan[id=$id, code=$code, name=$name, isDefault=$isDefault, installments=$installments]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.id != null) {
      json[r'id'] = this.id;
    } else {
      json[r'id'] = null;
    }
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'is_default'] = this.isDefault;
    json[r'installments'] = this.installments;
    return json;
  }

  /// Returns a new [InstallmentPlan] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InstallmentPlan? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "InstallmentPlan[id]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "InstallmentPlan[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "InstallmentPlan[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "InstallmentPlan[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "InstallmentPlan[name]" has a null value in JSON.');
        assert(json.containsKey(r'is_default'),
            'Required key "InstallmentPlan[is_default]" is missing from JSON.');
        assert(json[r'is_default'] != null,
            'Required key "InstallmentPlan[is_default]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "InstallmentPlan[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "InstallmentPlan[installments]" has a null value in JSON.');
        return true;
      }());

      return InstallmentPlan(
        id: mapValueOfType<String>(json, r'id'),
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        isDefault: mapValueOfType<bool>(json, r'is_default')!,
        installments: PlanInstallment.listFromJson(json[r'installments']),
      );
    }
    return null;
  }

  static List<InstallmentPlan> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InstallmentPlan>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InstallmentPlan.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InstallmentPlan> mapFromJson(dynamic json) {
    final map = <String, InstallmentPlan>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InstallmentPlan.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InstallmentPlan-objects as value to a dart map
  static Map<String, List<InstallmentPlan>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InstallmentPlan>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InstallmentPlan.listFromJson(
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
    'code',
    'name',
    'is_default',
    'installments',
  };
}
