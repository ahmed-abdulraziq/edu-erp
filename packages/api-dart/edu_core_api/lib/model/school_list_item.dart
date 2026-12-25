//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolListItem {
  /// Returns a new [SchoolListItem] instance.
  SchoolListItem({
    required this.tenantId,
    required this.shortCode,
    required this.name,
    required this.status,
    required this.createdAt,
    required this.campusCount,
    required this.subscription,
    required this.adminStatus,
    required this.selfService,
    required this.orderProblem,
  });

  String tenantId;

  String shortCode;

  LocalizedText name;

  String status;

  DateTime createdAt;

  int campusCount;

  SchoolSubscription? subscription;

  String adminStatus;

  bool selfService;

  String? orderProblem;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolListItem &&
          other.tenantId == tenantId &&
          other.shortCode == shortCode &&
          other.name == name &&
          other.status == status &&
          other.createdAt == createdAt &&
          other.campusCount == campusCount &&
          other.subscription == subscription &&
          other.adminStatus == adminStatus &&
          other.selfService == selfService &&
          other.orderProblem == orderProblem;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) +
      (shortCode.hashCode) +
      (name.hashCode) +
      (status.hashCode) +
      (createdAt.hashCode) +
      (campusCount.hashCode) +
      (subscription == null ? 0 : subscription!.hashCode) +
      (adminStatus.hashCode) +
      (selfService.hashCode) +
      (orderProblem == null ? 0 : orderProblem!.hashCode);

  @override
  String toString() =>
      'SchoolListItem[tenantId=$tenantId, shortCode=$shortCode, name=$name, status=$status, createdAt=$createdAt, campusCount=$campusCount, subscription=$subscription, adminStatus=$adminStatus, selfService=$selfService, orderProblem=$orderProblem]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'short_code'] = this.shortCode;
    json[r'name'] = this.name;
    json[r'status'] = this.status;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    json[r'campus_count'] = this.campusCount;
    if (this.subscription != null) {
      json[r'subscription'] = this.subscription;
    } else {
      json[r'subscription'] = null;
    }
    json[r'admin_status'] = this.adminStatus;
    json[r'self_service'] = this.selfService;
    if (this.orderProblem != null) {
      json[r'order_problem'] = this.orderProblem;
    } else {
      json[r'order_problem'] = null;
    }
    return json;
  }

  /// Returns a new [SchoolListItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolListItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "SchoolListItem[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "SchoolListItem[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "SchoolListItem[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "SchoolListItem[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "SchoolListItem[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SchoolListItem[name]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "SchoolListItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "SchoolListItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "SchoolListItem[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "SchoolListItem[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'campus_count'),
            'Required key "SchoolListItem[campus_count]" is missing from JSON.');
        assert(json[r'campus_count'] != null,
            'Required key "SchoolListItem[campus_count]" has a null value in JSON.');
        assert(json.containsKey(r'subscription'),
            'Required key "SchoolListItem[subscription]" is missing from JSON.');
        assert(json.containsKey(r'admin_status'),
            'Required key "SchoolListItem[admin_status]" is missing from JSON.');
        assert(json[r'admin_status'] != null,
            'Required key "SchoolListItem[admin_status]" has a null value in JSON.');
        assert(json.containsKey(r'self_service'),
            'Required key "SchoolListItem[self_service]" is missing from JSON.');
        assert(json[r'self_service'] != null,
            'Required key "SchoolListItem[self_service]" has a null value in JSON.');
        assert(json.containsKey(r'order_problem'),
            'Required key "SchoolListItem[order_problem]" is missing from JSON.');
        return true;
      }());

      return SchoolListItem(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        status: mapValueOfType<String>(json, r'status')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        campusCount: mapValueOfType<int>(json, r'campus_count')!,
        subscription: SchoolSubscription.fromJson(json[r'subscription']),
        adminStatus: mapValueOfType<String>(json, r'admin_status')!,
        selfService: mapValueOfType<bool>(json, r'self_service')!,
        orderProblem: mapValueOfType<String>(json, r'order_problem'),
      );
    }
    return null;
  }

  static List<SchoolListItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolListItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolListItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolListItem> mapFromJson(dynamic json) {
    final map = <String, SchoolListItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolListItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolListItem-objects as value to a dart map
  static Map<String, List<SchoolListItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolListItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolListItem.listFromJson(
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
    'created_at',
    'campus_count',
    'subscription',
    'admin_status',
    'self_service',
    'order_problem',
  };
}
