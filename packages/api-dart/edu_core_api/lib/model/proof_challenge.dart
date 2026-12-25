//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ProofChallenge {
  /// Returns a new [ProofChallenge] instance.
  ProofChallenge({
    required this.token,
    required this.salt,
    required this.target,
    required this.max,
  });

  String token;

  String salt;

  String target;

  int max;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProofChallenge &&
          other.token == token &&
          other.salt == salt &&
          other.target == target &&
          other.max == max;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (token.hashCode) + (salt.hashCode) + (target.hashCode) + (max.hashCode);

  @override
  String toString() =>
      'ProofChallenge[token=$token, salt=$salt, target=$target, max=$max]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'token'] = this.token;
    json[r'salt'] = this.salt;
    json[r'target'] = this.target;
    json[r'max'] = this.max;
    return json;
  }

  /// Returns a new [ProofChallenge] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ProofChallenge? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'token'),
            'Required key "ProofChallenge[token]" is missing from JSON.');
        assert(json[r'token'] != null,
            'Required key "ProofChallenge[token]" has a null value in JSON.');
        assert(json.containsKey(r'salt'),
            'Required key "ProofChallenge[salt]" is missing from JSON.');
        assert(json[r'salt'] != null,
            'Required key "ProofChallenge[salt]" has a null value in JSON.');
        assert(json.containsKey(r'target'),
            'Required key "ProofChallenge[target]" is missing from JSON.');
        assert(json[r'target'] != null,
            'Required key "ProofChallenge[target]" has a null value in JSON.');
        assert(json.containsKey(r'max'),
            'Required key "ProofChallenge[max]" is missing from JSON.');
        assert(json[r'max'] != null,
            'Required key "ProofChallenge[max]" has a null value in JSON.');
        return true;
      }());

      return ProofChallenge(
        token: mapValueOfType<String>(json, r'token')!,
        salt: mapValueOfType<String>(json, r'salt')!,
        target: mapValueOfType<String>(json, r'target')!,
        max: mapValueOfType<int>(json, r'max')!,
      );
    }
    return null;
  }

  static List<ProofChallenge> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ProofChallenge>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ProofChallenge.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ProofChallenge> mapFromJson(dynamic json) {
    final map = <String, ProofChallenge>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ProofChallenge.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ProofChallenge-objects as value to a dart map
  static Map<String, List<ProofChallenge>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ProofChallenge>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ProofChallenge.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'token',
    'salt',
    'target',
    'max',
  };
}
