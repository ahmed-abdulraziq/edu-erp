//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolCreated {
  /// Returns a new [SchoolCreated] instance.
  SchoolCreated({
    required this.organizationId,
    required this.tenantId,
    this.campuses = const [],
  });

  String organizationId;

  String tenantId;

  List<CampusCreated> campuses;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolCreated &&
          other.organizationId == organizationId &&
          other.tenantId == tenantId &&
          _deepEquality.equals(other.campuses, campuses);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (organizationId.hashCode) + (tenantId.hashCode) + (campuses.hashCode);

  @override
  String toString() =>
      'SchoolCreated[organizationId=$organizationId, tenantId=$tenantId, campuses=$campuses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'organization_id'] = this.organizationId;
    json[r'tenant_id'] = this.tenantId;
    json[r'campuses'] = this.campuses;
    return json;
  }

  /// Returns a new [SchoolCreated] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolCreated? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'organization_id'),
            'Required key "SchoolCreated[organization_id]" is missing from JSON.');
        assert(json[r'organization_id'] != null,
            'Required key "SchoolCreated[organization_id]" has a null value in JSON.');
        assert(json.containsKey(r'tenant_id'),
            'Required key "SchoolCreated[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "SchoolCreated[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'campuses'),
            'Required key "SchoolCreated[campuses]" is missing from JSON.');
        assert(json[r'campuses'] != null,
            'Required key "SchoolCreated[campuses]" has a null value in JSON.');
        return true;
      }());

      return SchoolCreated(
        organizationId: mapValueOfType<String>(json, r'organization_id')!,
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        campuses: CampusCreated.listFromJson(json[r'campuses']),
      );
    }
    return null;
  }

  static List<SchoolCreated> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolCreated>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolCreated.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolCreated> mapFromJson(dynamic json) {
    final map = <String, SchoolCreated>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolCreated.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolCreated-objects as value to a dart map
  static Map<String, List<SchoolCreated>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolCreated>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolCreated.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'organization_id',
    'tenant_id',
    'campuses',
  };
}
