//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PortalAccount {
  /// Returns a new [PortalAccount] instance.
  PortalAccount({
    required this.open,
    required this.status,
    required this.username,
    required this.consentedBy,
    required this.consentedAt,
    required this.stoppedAt,
    required this.stoppedBySchool,
  });

  bool open;

  String status;

  String? username;

  LocalizedText? consentedBy;

  DateTime? consentedAt;

  DateTime? stoppedAt;

  bool stoppedBySchool;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PortalAccount &&
          other.open == open &&
          other.status == status &&
          other.username == username &&
          other.consentedBy == consentedBy &&
          other.consentedAt == consentedAt &&
          other.stoppedAt == stoppedAt &&
          other.stoppedBySchool == stoppedBySchool;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (open.hashCode) +
      (status.hashCode) +
      (username == null ? 0 : username!.hashCode) +
      (consentedBy == null ? 0 : consentedBy!.hashCode) +
      (consentedAt == null ? 0 : consentedAt!.hashCode) +
      (stoppedAt == null ? 0 : stoppedAt!.hashCode) +
      (stoppedBySchool.hashCode);

  @override
  String toString() =>
      'PortalAccount[open=$open, status=$status, username=$username, consentedBy=$consentedBy, consentedAt=$consentedAt, stoppedAt=$stoppedAt, stoppedBySchool=$stoppedBySchool]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'open'] = this.open;
    json[r'status'] = this.status;
    if (this.username != null) {
      json[r'username'] = this.username;
    } else {
      json[r'username'] = null;
    }
    if (this.consentedBy != null) {
      json[r'consented_by'] = this.consentedBy;
    } else {
      json[r'consented_by'] = null;
    }
    if (this.consentedAt != null) {
      json[r'consented_at'] = this.consentedAt!.toUtc().toIso8601String();
    } else {
      json[r'consented_at'] = null;
    }
    if (this.stoppedAt != null) {
      json[r'stopped_at'] = this.stoppedAt!.toUtc().toIso8601String();
    } else {
      json[r'stopped_at'] = null;
    }
    json[r'stopped_by_school'] = this.stoppedBySchool;
    return json;
  }

  /// Returns a new [PortalAccount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PortalAccount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'open'),
            'Required key "PortalAccount[open]" is missing from JSON.');
        assert(json[r'open'] != null,
            'Required key "PortalAccount[open]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "PortalAccount[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "PortalAccount[status]" has a null value in JSON.');
        assert(json.containsKey(r'username'),
            'Required key "PortalAccount[username]" is missing from JSON.');
        assert(json.containsKey(r'consented_by'),
            'Required key "PortalAccount[consented_by]" is missing from JSON.');
        assert(json.containsKey(r'consented_at'),
            'Required key "PortalAccount[consented_at]" is missing from JSON.');
        assert(json.containsKey(r'stopped_at'),
            'Required key "PortalAccount[stopped_at]" is missing from JSON.');
        assert(json.containsKey(r'stopped_by_school'),
            'Required key "PortalAccount[stopped_by_school]" is missing from JSON.');
        assert(json[r'stopped_by_school'] != null,
            'Required key "PortalAccount[stopped_by_school]" has a null value in JSON.');
        return true;
      }());

      return PortalAccount(
        open: mapValueOfType<bool>(json, r'open')!,
        status: mapValueOfType<String>(json, r'status')!,
        username: mapValueOfType<String>(json, r'username'),
        consentedBy: LocalizedText.fromJson(json[r'consented_by']),
        consentedAt: mapDateTime(json, r'consented_at', r''),
        stoppedAt: mapDateTime(json, r'stopped_at', r''),
        stoppedBySchool: mapValueOfType<bool>(json, r'stopped_by_school')!,
      );
    }
    return null;
  }

  static List<PortalAccount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PortalAccount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PortalAccount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PortalAccount> mapFromJson(dynamic json) {
    final map = <String, PortalAccount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PortalAccount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PortalAccount-objects as value to a dart map
  static Map<String, List<PortalAccount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PortalAccount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PortalAccount.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'open',
    'status',
    'username',
    'consented_by',
    'consented_at',
    'stopped_at',
    'stopped_by_school',
  };
}
