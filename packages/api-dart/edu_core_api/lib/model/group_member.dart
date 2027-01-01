//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupMember {
  /// Returns a new [GroupMember] instance.
  GroupMember({
    required this.tenantId,
    required this.shortCode,
    required this.name,
    required this.status,
    required this.enrolled,
    required this.expected,
    required this.ownContractUntil,
  });

  String tenantId;

  String shortCode;

  LocalizedText name;

  String status;

  double? enrolled;

  double? expected;

  DateTime? ownContractUntil;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupMember &&
          other.tenantId == tenantId &&
          other.shortCode == shortCode &&
          other.name == name &&
          other.status == status &&
          other.enrolled == enrolled &&
          other.expected == expected &&
          other.ownContractUntil == ownContractUntil;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) +
      (shortCode.hashCode) +
      (name.hashCode) +
      (status.hashCode) +
      (enrolled == null ? 0 : enrolled!.hashCode) +
      (expected == null ? 0 : expected!.hashCode) +
      (ownContractUntil == null ? 0 : ownContractUntil!.hashCode);

  @override
  String toString() =>
      'GroupMember[tenantId=$tenantId, shortCode=$shortCode, name=$name, status=$status, enrolled=$enrolled, expected=$expected, ownContractUntil=$ownContractUntil]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'short_code'] = this.shortCode;
    json[r'name'] = this.name;
    json[r'status'] = this.status;
    if (this.enrolled != null) {
      json[r'enrolled'] = this.enrolled;
    } else {
      json[r'enrolled'] = null;
    }
    if (this.expected != null) {
      json[r'expected'] = this.expected;
    } else {
      json[r'expected'] = null;
    }
    if (this.ownContractUntil != null) {
      json[r'own_contract_until'] =
          _dateFormatter.format(this.ownContractUntil!);
    } else {
      json[r'own_contract_until'] = null;
    }
    return json;
  }

  /// Returns a new [GroupMember] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupMember? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "GroupMember[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "GroupMember[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "GroupMember[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "GroupMember[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GroupMember[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GroupMember[name]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "GroupMember[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "GroupMember[status]" has a null value in JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "GroupMember[enrolled]" is missing from JSON.');
        assert(json.containsKey(r'expected'),
            'Required key "GroupMember[expected]" is missing from JSON.');
        assert(json.containsKey(r'own_contract_until'),
            'Required key "GroupMember[own_contract_until]" is missing from JSON.');
        return true;
      }());

      return GroupMember(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        status: mapValueOfType<String>(json, r'status')!,
        enrolled: mapValueOfType<double>(json, r'enrolled'),
        expected: mapValueOfType<double>(json, r'expected'),
        ownContractUntil: mapDateTime(json, r'own_contract_until', r''),
      );
    }
    return null;
  }

  static List<GroupMember> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupMember>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupMember.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupMember> mapFromJson(dynamic json) {
    final map = <String, GroupMember>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupMember.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupMember-objects as value to a dart map
  static Map<String, List<GroupMember>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupMember>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupMember.listFromJson(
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
    'short_code',
    'name',
    'status',
    'enrolled',
    'expected',
    'own_contract_until',
  };
}
