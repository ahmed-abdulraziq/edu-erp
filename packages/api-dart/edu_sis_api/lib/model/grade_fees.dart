//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeFees {
  /// Returns a new [GradeFees] instance.
  GradeFees({
    required this.gradeId,
    required this.stageName,
    required this.gradeName,
    this.amounts = const [],
  });

  String gradeId;

  LocalizedText? stageName;

  LocalizedText? gradeName;

  List<ItemAmount> amounts;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeFees &&
          other.gradeId == gradeId &&
          other.stageName == stageName &&
          other.gradeName == gradeName &&
          _deepEquality.equals(other.amounts, amounts);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (stageName == null ? 0 : stageName!.hashCode) +
      (gradeName == null ? 0 : gradeName!.hashCode) +
      (amounts.hashCode);

  @override
  String toString() =>
      'GradeFees[gradeId=$gradeId, stageName=$stageName, gradeName=$gradeName, amounts=$amounts]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    if (this.stageName != null) {
      json[r'stage_name'] = this.stageName;
    } else {
      json[r'stage_name'] = null;
    }
    if (this.gradeName != null) {
      json[r'grade_name'] = this.gradeName;
    } else {
      json[r'grade_name'] = null;
    }
    json[r'amounts'] = this.amounts;
    return json;
  }

  /// Returns a new [GradeFees] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeFees? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "GradeFees[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "GradeFees[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'stage_name'),
            'Required key "GradeFees[stage_name]" is missing from JSON.');
        assert(json.containsKey(r'grade_name'),
            'Required key "GradeFees[grade_name]" is missing from JSON.');
        assert(json.containsKey(r'amounts'),
            'Required key "GradeFees[amounts]" is missing from JSON.');
        assert(json[r'amounts'] != null,
            'Required key "GradeFees[amounts]" has a null value in JSON.');
        return true;
      }());

      return GradeFees(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        stageName: LocalizedText.fromJson(json[r'stage_name']),
        gradeName: LocalizedText.fromJson(json[r'grade_name']),
        amounts: ItemAmount.listFromJson(json[r'amounts']),
      );
    }
    return null;
  }

  static List<GradeFees> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeFees>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeFees.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeFees> mapFromJson(dynamic json) {
    final map = <String, GradeFees>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeFees.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeFees-objects as value to a dart map
  static Map<String, List<GradeFees>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeFees>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeFees.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_id',
    'stage_name',
    'grade_name',
    'amounts',
  };
}
