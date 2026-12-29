//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupSchoolItem {
  /// Returns a new [GroupSchoolItem] instance.
  GroupSchoolItem({
    required this.linkId,
    required this.tenantId,
    required this.shortCode,
    required this.name,
    required this.linkType,
    required this.validFrom,
    required this.validTo,
    required this.detailed,
    required this.familyIndex,
    required this.documentRef,
    required this.endDocumentRef,
  });

  String linkId;

  String tenantId;

  String shortCode;

  LocalizedText name;

  String linkType;

  DateTime validFrom;

  DateTime? validTo;

  bool detailed;

  bool familyIndex;

  String? documentRef;

  String? endDocumentRef;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupSchoolItem &&
          other.linkId == linkId &&
          other.tenantId == tenantId &&
          other.shortCode == shortCode &&
          other.name == name &&
          other.linkType == linkType &&
          other.validFrom == validFrom &&
          other.validTo == validTo &&
          other.detailed == detailed &&
          other.familyIndex == familyIndex &&
          other.documentRef == documentRef &&
          other.endDocumentRef == endDocumentRef;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (linkId.hashCode) +
      (tenantId.hashCode) +
      (shortCode.hashCode) +
      (name.hashCode) +
      (linkType.hashCode) +
      (validFrom.hashCode) +
      (validTo == null ? 0 : validTo!.hashCode) +
      (detailed.hashCode) +
      (familyIndex.hashCode) +
      (documentRef == null ? 0 : documentRef!.hashCode) +
      (endDocumentRef == null ? 0 : endDocumentRef!.hashCode);

  @override
  String toString() =>
      'GroupSchoolItem[linkId=$linkId, tenantId=$tenantId, shortCode=$shortCode, name=$name, linkType=$linkType, validFrom=$validFrom, validTo=$validTo, detailed=$detailed, familyIndex=$familyIndex, documentRef=$documentRef, endDocumentRef=$endDocumentRef]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'link_id'] = this.linkId;
    json[r'tenant_id'] = this.tenantId;
    json[r'short_code'] = this.shortCode;
    json[r'name'] = this.name;
    json[r'link_type'] = this.linkType;
    json[r'valid_from'] = _dateFormatter.format(this.validFrom);
    if (this.validTo != null) {
      json[r'valid_to'] = _dateFormatter.format(this.validTo!);
    } else {
      json[r'valid_to'] = null;
    }
    json[r'detailed'] = this.detailed;
    json[r'family_index'] = this.familyIndex;
    if (this.documentRef != null) {
      json[r'document_ref'] = this.documentRef;
    } else {
      json[r'document_ref'] = null;
    }
    if (this.endDocumentRef != null) {
      json[r'end_document_ref'] = this.endDocumentRef;
    } else {
      json[r'end_document_ref'] = null;
    }
    return json;
  }

  /// Returns a new [GroupSchoolItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupSchoolItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'link_id'),
            'Required key "GroupSchoolItem[link_id]" is missing from JSON.');
        assert(json[r'link_id'] != null,
            'Required key "GroupSchoolItem[link_id]" has a null value in JSON.');
        assert(json.containsKey(r'tenant_id'),
            'Required key "GroupSchoolItem[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "GroupSchoolItem[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "GroupSchoolItem[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "GroupSchoolItem[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GroupSchoolItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "GroupSchoolItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'link_type'),
            'Required key "GroupSchoolItem[link_type]" is missing from JSON.');
        assert(json[r'link_type'] != null,
            'Required key "GroupSchoolItem[link_type]" has a null value in JSON.');
        assert(json.containsKey(r'valid_from'),
            'Required key "GroupSchoolItem[valid_from]" is missing from JSON.');
        assert(json[r'valid_from'] != null,
            'Required key "GroupSchoolItem[valid_from]" has a null value in JSON.');
        assert(json.containsKey(r'valid_to'),
            'Required key "GroupSchoolItem[valid_to]" is missing from JSON.');
        assert(json.containsKey(r'detailed'),
            'Required key "GroupSchoolItem[detailed]" is missing from JSON.');
        assert(json[r'detailed'] != null,
            'Required key "GroupSchoolItem[detailed]" has a null value in JSON.');
        assert(json.containsKey(r'family_index'),
            'Required key "GroupSchoolItem[family_index]" is missing from JSON.');
        assert(json[r'family_index'] != null,
            'Required key "GroupSchoolItem[family_index]" has a null value in JSON.');
        assert(json.containsKey(r'document_ref'),
            'Required key "GroupSchoolItem[document_ref]" is missing from JSON.');
        assert(json.containsKey(r'end_document_ref'),
            'Required key "GroupSchoolItem[end_document_ref]" is missing from JSON.');
        return true;
      }());

      return GroupSchoolItem(
        linkId: mapValueOfType<String>(json, r'link_id')!,
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        linkType: mapValueOfType<String>(json, r'link_type')!,
        validFrom: mapDateTime(json, r'valid_from', r'')!,
        validTo: mapDateTime(json, r'valid_to', r''),
        detailed: mapValueOfType<bool>(json, r'detailed')!,
        familyIndex: mapValueOfType<bool>(json, r'family_index')!,
        documentRef: mapValueOfType<String>(json, r'document_ref'),
        endDocumentRef: mapValueOfType<String>(json, r'end_document_ref'),
      );
    }
    return null;
  }

  static List<GroupSchoolItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupSchoolItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupSchoolItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupSchoolItem> mapFromJson(dynamic json) {
    final map = <String, GroupSchoolItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupSchoolItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupSchoolItem-objects as value to a dart map
  static Map<String, List<GroupSchoolItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupSchoolItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupSchoolItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'link_id',
    'tenant_id',
    'short_code',
    'name',
    'link_type',
    'valid_from',
    'valid_to',
    'detailed',
    'family_index',
    'document_ref',
    'end_document_ref',
  };
}
