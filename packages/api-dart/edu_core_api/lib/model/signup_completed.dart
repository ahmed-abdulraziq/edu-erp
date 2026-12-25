//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupCompleted {
  /// Returns a new [SignupCompleted] instance.
  SignupCompleted({
    required this.tenantId,
    required this.trialEndsOn,
    required this.login,
  });

  String tenantId;

  DateTime trialEndsOn;

  PasswordLoginResponse login;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SignupCompleted &&
          other.tenantId == tenantId &&
          other.trialEndsOn == trialEndsOn &&
          other.login == login;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) + (trialEndsOn.hashCode) + (login.hashCode);

  @override
  String toString() =>
      'SignupCompleted[tenantId=$tenantId, trialEndsOn=$trialEndsOn, login=$login]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'trial_ends_on'] = _dateFormatter.format(this.trialEndsOn);
    json[r'login'] = this.login;
    return json;
  }

  /// Returns a new [SignupCompleted] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignupCompleted? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "SignupCompleted[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "SignupCompleted[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'trial_ends_on'),
            'Required key "SignupCompleted[trial_ends_on]" is missing from JSON.');
        assert(json[r'trial_ends_on'] != null,
            'Required key "SignupCompleted[trial_ends_on]" has a null value in JSON.');
        assert(json.containsKey(r'login'),
            'Required key "SignupCompleted[login]" is missing from JSON.');
        assert(json[r'login'] != null,
            'Required key "SignupCompleted[login]" has a null value in JSON.');
        return true;
      }());

      return SignupCompleted(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        trialEndsOn: mapDateTime(json, r'trial_ends_on', r'')!,
        login: PasswordLoginResponse.fromJson(json[r'login'])!,
      );
    }
    return null;
  }

  static List<SignupCompleted> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SignupCompleted>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupCompleted.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignupCompleted> mapFromJson(dynamic json) {
    final map = <String, SignupCompleted>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignupCompleted.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignupCompleted-objects as value to a dart map
  static Map<String, List<SignupCompleted>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SignupCompleted>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignupCompleted.listFromJson(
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
    'trial_ends_on',
    'login',
  };
}
