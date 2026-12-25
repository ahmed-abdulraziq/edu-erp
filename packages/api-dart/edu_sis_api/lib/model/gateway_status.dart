//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GatewayStatus {
  /// Returns a new [GatewayStatus] instance.
  GatewayStatus({
    required this.connected,
    required this.gateway,
    required this.keyHint,
    required this.connectedAt,
    required this.sadadEnabled,
    required this.notified,
    required this.trial,
  });

  bool connected;

  String? gateway;

  String? keyHint;

  DateTime? connectedAt;

  bool sadadEnabled;

  bool notified;

  bool trial;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GatewayStatus &&
          other.connected == connected &&
          other.gateway == gateway &&
          other.keyHint == keyHint &&
          other.connectedAt == connectedAt &&
          other.sadadEnabled == sadadEnabled &&
          other.notified == notified &&
          other.trial == trial;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (connected.hashCode) +
      (gateway == null ? 0 : gateway!.hashCode) +
      (keyHint == null ? 0 : keyHint!.hashCode) +
      (connectedAt == null ? 0 : connectedAt!.hashCode) +
      (sadadEnabled.hashCode) +
      (notified.hashCode) +
      (trial.hashCode);

  @override
  String toString() =>
      'GatewayStatus[connected=$connected, gateway=$gateway, keyHint=$keyHint, connectedAt=$connectedAt, sadadEnabled=$sadadEnabled, notified=$notified, trial=$trial]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'connected'] = this.connected;
    if (this.gateway != null) {
      json[r'gateway'] = this.gateway;
    } else {
      json[r'gateway'] = null;
    }
    if (this.keyHint != null) {
      json[r'key_hint'] = this.keyHint;
    } else {
      json[r'key_hint'] = null;
    }
    if (this.connectedAt != null) {
      json[r'connected_at'] = this.connectedAt!.toUtc().toIso8601String();
    } else {
      json[r'connected_at'] = null;
    }
    json[r'sadad_enabled'] = this.sadadEnabled;
    json[r'notified'] = this.notified;
    json[r'trial'] = this.trial;
    return json;
  }

  /// Returns a new [GatewayStatus] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GatewayStatus? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'connected'),
            'Required key "GatewayStatus[connected]" is missing from JSON.');
        assert(json[r'connected'] != null,
            'Required key "GatewayStatus[connected]" has a null value in JSON.');
        assert(json.containsKey(r'gateway'),
            'Required key "GatewayStatus[gateway]" is missing from JSON.');
        assert(json.containsKey(r'key_hint'),
            'Required key "GatewayStatus[key_hint]" is missing from JSON.');
        assert(json.containsKey(r'connected_at'),
            'Required key "GatewayStatus[connected_at]" is missing from JSON.');
        assert(json.containsKey(r'sadad_enabled'),
            'Required key "GatewayStatus[sadad_enabled]" is missing from JSON.');
        assert(json[r'sadad_enabled'] != null,
            'Required key "GatewayStatus[sadad_enabled]" has a null value in JSON.');
        assert(json.containsKey(r'notified'),
            'Required key "GatewayStatus[notified]" is missing from JSON.');
        assert(json[r'notified'] != null,
            'Required key "GatewayStatus[notified]" has a null value in JSON.');
        assert(json.containsKey(r'trial'),
            'Required key "GatewayStatus[trial]" is missing from JSON.');
        assert(json[r'trial'] != null,
            'Required key "GatewayStatus[trial]" has a null value in JSON.');
        return true;
      }());

      return GatewayStatus(
        connected: mapValueOfType<bool>(json, r'connected')!,
        gateway: mapValueOfType<String>(json, r'gateway'),
        keyHint: mapValueOfType<String>(json, r'key_hint'),
        connectedAt: mapDateTime(json, r'connected_at', r''),
        sadadEnabled: mapValueOfType<bool>(json, r'sadad_enabled')!,
        notified: mapValueOfType<bool>(json, r'notified')!,
        trial: mapValueOfType<bool>(json, r'trial')!,
      );
    }
    return null;
  }

  static List<GatewayStatus> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GatewayStatus>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GatewayStatus.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GatewayStatus> mapFromJson(dynamic json) {
    final map = <String, GatewayStatus>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GatewayStatus.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GatewayStatus-objects as value to a dart map
  static Map<String, List<GatewayStatus>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GatewayStatus>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GatewayStatus.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'connected',
    'gateway',
    'key_hint',
    'connected_at',
    'sadad_enabled',
    'notified',
    'trial',
  };
}
