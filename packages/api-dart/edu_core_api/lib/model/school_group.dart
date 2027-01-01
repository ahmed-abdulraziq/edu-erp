//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolGroup {
  /// Returns a new [SchoolGroup] instance.
  SchoolGroup({
    required this.name,
    required this.linkType,
    required this.since,
    required this.details,
    required this.detailsApprovedAt,
    required this.familyIndex,
    required this.version,
  });

  LocalizedText name;

  String linkType;

  DateTime since;

  bool details;

  DateTime? detailsApprovedAt;

  bool familyIndex;

  int version;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolGroup &&
          other.name == name &&
          other.linkType == linkType &&
          other.since == since &&
          other.details == details &&
          other.detailsApprovedAt == detailsApprovedAt &&
          other.familyIndex == familyIndex &&
          other.version == version;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (linkType.hashCode) +
      (since.hashCode) +
      (details.hashCode) +
      (detailsApprovedAt == null ? 0 : detailsApprovedAt!.hashCode) +
      (familyIndex.hashCode) +
      (version.hashCode);

  @override
  String toString() =>
      'SchoolGroup[name=$name, linkType=$linkType, since=$since, details=$details, detailsApprovedAt=$detailsApprovedAt, familyIndex=$familyIndex, version=$version]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'link_type'] = this.linkType;
    json[r'since'] = _dateFormatter.format(this.since);
    json[r'details'] = this.details;
    if (this.detailsApprovedAt != null) {
      json[r'details_approved_at'] =
          this.detailsApprovedAt!.toUtc().toIso8601String();
    } else {
      json[r'details_approved_at'] = null;
    }
    json[r'family_index'] = this.familyIndex;
    json[r'version'] = this.version;
    return json;
  }

  /// Returns a new [SchoolGroup] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolGroup? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "SchoolGroup[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SchoolGroup[name]" has a null value in JSON.');
        assert(json.containsKey(r'link_type'),
            'Required key "SchoolGroup[link_type]" is missing from JSON.');
        assert(json[r'link_type'] != null,
            'Required key "SchoolGroup[link_type]" has a null value in JSON.');
        assert(json.containsKey(r'since'),
            'Required key "SchoolGroup[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "SchoolGroup[since]" has a null value in JSON.');
        assert(json.containsKey(r'details'),
            'Required key "SchoolGroup[details]" is missing from JSON.');
        assert(json[r'details'] != null,
            'Required key "SchoolGroup[details]" has a null value in JSON.');
        assert(json.containsKey(r'details_approved_at'),
            'Required key "SchoolGroup[details_approved_at]" is missing from JSON.');
        assert(json.containsKey(r'family_index'),
            'Required key "SchoolGroup[family_index]" is missing from JSON.');
        assert(json[r'family_index'] != null,
            'Required key "SchoolGroup[family_index]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "SchoolGroup[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "SchoolGroup[version]" has a null value in JSON.');
        return true;
      }());

      return SchoolGroup(
        name: LocalizedText.fromJson(json[r'name'])!,
        linkType: mapValueOfType<String>(json, r'link_type')!,
        since: mapDateTime(json, r'since', r'')!,
        details: mapValueOfType<bool>(json, r'details')!,
        detailsApprovedAt: mapDateTime(json, r'details_approved_at', r''),
        familyIndex: mapValueOfType<bool>(json, r'family_index')!,
        version: mapValueOfType<int>(json, r'version')!,
      );
    }
    return null;
  }

  static List<SchoolGroup> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolGroup>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolGroup.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolGroup> mapFromJson(dynamic json) {
    final map = <String, SchoolGroup>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolGroup.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolGroup-objects as value to a dart map
  static Map<String, List<SchoolGroup>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolGroup>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolGroup.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'link_type',
    'since',
    'details',
    'details_approved_at',
    'family_index',
    'version',
  };
}
