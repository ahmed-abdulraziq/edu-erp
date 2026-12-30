//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyGroupSchool {
  /// Returns a new [MyGroupSchool] instance.
  MyGroupSchool({
    required this.tenantId,
    required this.name,
    required this.linkType,
    required this.since,
    required this.detailed,
    required this.familyIndex,
    this.features = const [],
  });

  String tenantId;

  LocalizedText name;

  String linkType;

  DateTime since;

  bool detailed;

  bool familyIndex;

  List<String> features;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyGroupSchool &&
          other.tenantId == tenantId &&
          other.name == name &&
          other.linkType == linkType &&
          other.since == since &&
          other.detailed == detailed &&
          other.familyIndex == familyIndex &&
          _deepEquality.equals(other.features, features);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) +
      (name.hashCode) +
      (linkType.hashCode) +
      (since.hashCode) +
      (detailed.hashCode) +
      (familyIndex.hashCode) +
      (features.hashCode);

  @override
  String toString() =>
      'MyGroupSchool[tenantId=$tenantId, name=$name, linkType=$linkType, since=$since, detailed=$detailed, familyIndex=$familyIndex, features=$features]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'name'] = this.name;
    json[r'link_type'] = this.linkType;
    json[r'since'] = _dateFormatter.format(this.since);
    json[r'detailed'] = this.detailed;
    json[r'family_index'] = this.familyIndex;
    json[r'features'] = this.features;
    return json;
  }

  /// Returns a new [MyGroupSchool] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyGroupSchool? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "MyGroupSchool[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "MyGroupSchool[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "MyGroupSchool[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "MyGroupSchool[name]" has a null value in JSON.');
        assert(json.containsKey(r'link_type'),
            'Required key "MyGroupSchool[link_type]" is missing from JSON.');
        assert(json[r'link_type'] != null,
            'Required key "MyGroupSchool[link_type]" has a null value in JSON.');
        assert(json.containsKey(r'since'),
            'Required key "MyGroupSchool[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "MyGroupSchool[since]" has a null value in JSON.');
        assert(json.containsKey(r'detailed'),
            'Required key "MyGroupSchool[detailed]" is missing from JSON.');
        assert(json[r'detailed'] != null,
            'Required key "MyGroupSchool[detailed]" has a null value in JSON.');
        assert(json.containsKey(r'family_index'),
            'Required key "MyGroupSchool[family_index]" is missing from JSON.');
        assert(json[r'family_index'] != null,
            'Required key "MyGroupSchool[family_index]" has a null value in JSON.');
        assert(json.containsKey(r'features'),
            'Required key "MyGroupSchool[features]" is missing from JSON.');
        assert(json[r'features'] != null,
            'Required key "MyGroupSchool[features]" has a null value in JSON.');
        return true;
      }());

      return MyGroupSchool(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        linkType: mapValueOfType<String>(json, r'link_type')!,
        since: mapDateTime(json, r'since', r'')!,
        detailed: mapValueOfType<bool>(json, r'detailed')!,
        familyIndex: mapValueOfType<bool>(json, r'family_index')!,
        features: json[r'features'] is Iterable
            ? (json[r'features'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<MyGroupSchool> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyGroupSchool>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyGroupSchool.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyGroupSchool> mapFromJson(dynamic json) {
    final map = <String, MyGroupSchool>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyGroupSchool.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyGroupSchool-objects as value to a dart map
  static Map<String, List<MyGroupSchool>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyGroupSchool>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyGroupSchool.listFromJson(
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
    'name',
    'link_type',
    'since',
    'detailed',
    'family_index',
    'features',
  };
}
