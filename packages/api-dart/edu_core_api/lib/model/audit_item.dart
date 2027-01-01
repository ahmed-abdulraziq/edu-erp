//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AuditItem {
  /// Returns a new [AuditItem] instance.
  AuditItem({
    required this.id,
    required this.occurredAt,
    required this.category,
    required this.action,
    required this.actionName,
    required this.outcome,
    required this.actor,
    required this.resource,
    required this.ipAddress,
    required this.school,
  });

  String id;

  DateTime occurredAt;

  String category;

  String action;

  LocalizedText actionName;

  String outcome;

  AuditActor actor;

  AuditResource? resource;

  String? ipAddress;

  LocalizedText? school;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AuditItem &&
          other.id == id &&
          other.occurredAt == occurredAt &&
          other.category == category &&
          other.action == action &&
          other.actionName == actionName &&
          other.outcome == outcome &&
          other.actor == actor &&
          other.resource == resource &&
          other.ipAddress == ipAddress &&
          other.school == school;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (occurredAt.hashCode) +
      (category.hashCode) +
      (action.hashCode) +
      (actionName.hashCode) +
      (outcome.hashCode) +
      (actor.hashCode) +
      (resource == null ? 0 : resource!.hashCode) +
      (ipAddress == null ? 0 : ipAddress!.hashCode) +
      (school == null ? 0 : school!.hashCode);

  @override
  String toString() =>
      'AuditItem[id=$id, occurredAt=$occurredAt, category=$category, action=$action, actionName=$actionName, outcome=$outcome, actor=$actor, resource=$resource, ipAddress=$ipAddress, school=$school]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'occurred_at'] = this.occurredAt.toUtc().toIso8601String();
    json[r'category'] = this.category;
    json[r'action'] = this.action;
    json[r'action_name'] = this.actionName;
    json[r'outcome'] = this.outcome;
    json[r'actor'] = this.actor;
    if (this.resource != null) {
      json[r'resource'] = this.resource;
    } else {
      json[r'resource'] = null;
    }
    if (this.ipAddress != null) {
      json[r'ip_address'] = this.ipAddress;
    } else {
      json[r'ip_address'] = null;
    }
    if (this.school != null) {
      json[r'school'] = this.school;
    } else {
      json[r'school'] = null;
    }
    return json;
  }

  /// Returns a new [AuditItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AuditItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "AuditItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "AuditItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'occurred_at'),
            'Required key "AuditItem[occurred_at]" is missing from JSON.');
        assert(json[r'occurred_at'] != null,
            'Required key "AuditItem[occurred_at]" has a null value in JSON.');
        assert(json.containsKey(r'category'),
            'Required key "AuditItem[category]" is missing from JSON.');
        assert(json[r'category'] != null,
            'Required key "AuditItem[category]" has a null value in JSON.');
        assert(json.containsKey(r'action'),
            'Required key "AuditItem[action]" is missing from JSON.');
        assert(json[r'action'] != null,
            'Required key "AuditItem[action]" has a null value in JSON.');
        assert(json.containsKey(r'action_name'),
            'Required key "AuditItem[action_name]" is missing from JSON.');
        assert(json[r'action_name'] != null,
            'Required key "AuditItem[action_name]" has a null value in JSON.');
        assert(json.containsKey(r'outcome'),
            'Required key "AuditItem[outcome]" is missing from JSON.');
        assert(json[r'outcome'] != null,
            'Required key "AuditItem[outcome]" has a null value in JSON.');
        assert(json.containsKey(r'actor'),
            'Required key "AuditItem[actor]" is missing from JSON.');
        assert(json[r'actor'] != null,
            'Required key "AuditItem[actor]" has a null value in JSON.');
        assert(json.containsKey(r'resource'),
            'Required key "AuditItem[resource]" is missing from JSON.');
        assert(json.containsKey(r'ip_address'),
            'Required key "AuditItem[ip_address]" is missing from JSON.');
        assert(json.containsKey(r'school'),
            'Required key "AuditItem[school]" is missing from JSON.');
        return true;
      }());

      return AuditItem(
        id: mapValueOfType<String>(json, r'id')!,
        occurredAt: mapDateTime(json, r'occurred_at', r'')!,
        category: mapValueOfType<String>(json, r'category')!,
        action: mapValueOfType<String>(json, r'action')!,
        actionName: LocalizedText.fromJson(json[r'action_name'])!,
        outcome: mapValueOfType<String>(json, r'outcome')!,
        actor: AuditActor.fromJson(json[r'actor'])!,
        resource: AuditResource.fromJson(json[r'resource']),
        ipAddress: mapValueOfType<String>(json, r'ip_address'),
        school: LocalizedText.fromJson(json[r'school']),
      );
    }
    return null;
  }

  static List<AuditItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AuditItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AuditItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AuditItem> mapFromJson(dynamic json) {
    final map = <String, AuditItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AuditItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AuditItem-objects as value to a dart map
  static Map<String, List<AuditItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AuditItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AuditItem.listFromJson(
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
    'occurred_at',
    'category',
    'action',
    'action_name',
    'outcome',
    'actor',
    'resource',
    'ip_address',
    'school',
  };
}
