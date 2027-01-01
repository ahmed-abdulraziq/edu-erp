//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupSchoolTerms {
  /// Returns a new [GroupSchoolTerms] instance.
  GroupSchoolTerms({
    required this.tenantId,
    required this.students,
    required this.assistedSetup,
  });

  String? tenantId;

  double students;

  bool assistedSetup;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupSchoolTerms &&
          other.tenantId == tenantId &&
          other.students == students &&
          other.assistedSetup == assistedSetup;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId == null ? 0 : tenantId!.hashCode) +
      (students.hashCode) +
      (assistedSetup.hashCode);

  @override
  String toString() =>
      'GroupSchoolTerms[tenantId=$tenantId, students=$students, assistedSetup=$assistedSetup]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.tenantId != null) {
      json[r'tenant_id'] = this.tenantId;
    } else {
      json[r'tenant_id'] = null;
    }
    json[r'students'] = this.students;
    json[r'assisted_setup'] = this.assistedSetup;
    return json;
  }

  /// Returns a new [GroupSchoolTerms] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupSchoolTerms? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "GroupSchoolTerms[tenant_id]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "GroupSchoolTerms[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "GroupSchoolTerms[students]" has a null value in JSON.');
        assert(json.containsKey(r'assisted_setup'),
            'Required key "GroupSchoolTerms[assisted_setup]" is missing from JSON.');
        assert(json[r'assisted_setup'] != null,
            'Required key "GroupSchoolTerms[assisted_setup]" has a null value in JSON.');
        return true;
      }());

      return GroupSchoolTerms(
        tenantId: mapValueOfType<String>(json, r'tenant_id'),
        students: mapValueOfType<double>(json, r'students')!,
        assistedSetup: mapValueOfType<bool>(json, r'assisted_setup')!,
      );
    }
    return null;
  }

  static List<GroupSchoolTerms> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupSchoolTerms>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupSchoolTerms.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupSchoolTerms> mapFromJson(dynamic json) {
    final map = <String, GroupSchoolTerms>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupSchoolTerms.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupSchoolTerms-objects as value to a dart map
  static Map<String, List<GroupSchoolTerms>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupSchoolTerms>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupSchoolTerms.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tenant_id',
    'students',
    'assisted_setup',
  };
}
