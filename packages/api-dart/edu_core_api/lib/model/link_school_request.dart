//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LinkSchoolRequest {
  /// Returns a new [LinkSchoolRequest] instance.
  LinkSchoolRequest({
    required this.schoolTenantId,
    required this.linkType,
    required this.documentRef,
  });

  String? schoolTenantId;

  String? linkType;

  String? documentRef;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LinkSchoolRequest &&
          other.schoolTenantId == schoolTenantId &&
          other.linkType == linkType &&
          other.documentRef == documentRef;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolTenantId == null ? 0 : schoolTenantId!.hashCode) +
      (linkType == null ? 0 : linkType!.hashCode) +
      (documentRef == null ? 0 : documentRef!.hashCode);

  @override
  String toString() =>
      'LinkSchoolRequest[schoolTenantId=$schoolTenantId, linkType=$linkType, documentRef=$documentRef]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.schoolTenantId != null) {
      json[r'school_tenant_id'] = this.schoolTenantId;
    } else {
      json[r'school_tenant_id'] = null;
    }
    if (this.linkType != null) {
      json[r'link_type'] = this.linkType;
    } else {
      json[r'link_type'] = null;
    }
    if (this.documentRef != null) {
      json[r'document_ref'] = this.documentRef;
    } else {
      json[r'document_ref'] = null;
    }
    return json;
  }

  /// Returns a new [LinkSchoolRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LinkSchoolRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_tenant_id'),
            'Required key "LinkSchoolRequest[school_tenant_id]" is missing from JSON.');
        assert(json.containsKey(r'link_type'),
            'Required key "LinkSchoolRequest[link_type]" is missing from JSON.');
        assert(json.containsKey(r'document_ref'),
            'Required key "LinkSchoolRequest[document_ref]" is missing from JSON.');
        return true;
      }());

      return LinkSchoolRequest(
        schoolTenantId: mapValueOfType<String>(json, r'school_tenant_id'),
        linkType: mapValueOfType<String>(json, r'link_type'),
        documentRef: mapValueOfType<String>(json, r'document_ref'),
      );
    }
    return null;
  }

  static List<LinkSchoolRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LinkSchoolRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LinkSchoolRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LinkSchoolRequest> mapFromJson(dynamic json) {
    final map = <String, LinkSchoolRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LinkSchoolRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LinkSchoolRequest-objects as value to a dart map
  static Map<String, List<LinkSchoolRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LinkSchoolRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LinkSchoolRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school_tenant_id',
    'link_type',
    'document_ref',
  };
}
