//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ConnectGatewayRequest {
  /// Returns a new [ConnectGatewayRequest] instance.
  ConnectGatewayRequest({
    required this.secretKey,
  });

  String? secretKey;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ConnectGatewayRequest && other.secretKey == secretKey;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (secretKey == null ? 0 : secretKey!.hashCode);

  @override
  String toString() => 'ConnectGatewayRequest[secretKey=$secretKey]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.secretKey != null) {
      json[r'secret_key'] = this.secretKey;
    } else {
      json[r'secret_key'] = null;
    }
    return json;
  }

  /// Returns a new [ConnectGatewayRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ConnectGatewayRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'secret_key'),
            'Required key "ConnectGatewayRequest[secret_key]" is missing from JSON.');
        return true;
      }());

      return ConnectGatewayRequest(
        secretKey: mapValueOfType<String>(json, r'secret_key'),
      );
    }
    return null;
  }

  static List<ConnectGatewayRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ConnectGatewayRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ConnectGatewayRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ConnectGatewayRequest> mapFromJson(dynamic json) {
    final map = <String, ConnectGatewayRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ConnectGatewayRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ConnectGatewayRequest-objects as value to a dart map
  static Map<String, List<ConnectGatewayRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ConnectGatewayRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ConnectGatewayRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'secret_key',
  };
}
