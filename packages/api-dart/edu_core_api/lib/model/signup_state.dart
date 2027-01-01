//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupState {
  /// Returns a new [SignupState] instance.
  SignupState({
    required this.step,
    required this.email,
    required this.phone,
    required this.codeSent,
  });

  String step;

  String? email;

  String? phone;

  bool codeSent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SignupState &&
          other.step == step &&
          other.email == email &&
          other.phone == phone &&
          other.codeSent == codeSent;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (step.hashCode) +
      (email == null ? 0 : email!.hashCode) +
      (phone == null ? 0 : phone!.hashCode) +
      (codeSent.hashCode);

  @override
  String toString() =>
      'SignupState[step=$step, email=$email, phone=$phone, codeSent=$codeSent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'step'] = this.step;
    if (this.email != null) {
      json[r'email'] = this.email;
    } else {
      json[r'email'] = null;
    }
    if (this.phone != null) {
      json[r'phone'] = this.phone;
    } else {
      json[r'phone'] = null;
    }
    json[r'code_sent'] = this.codeSent;
    return json;
  }

  /// Returns a new [SignupState] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignupState? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'step'),
            'Required key "SignupState[step]" is missing from JSON.');
        assert(json[r'step'] != null,
            'Required key "SignupState[step]" has a null value in JSON.');
        assert(json.containsKey(r'email'),
            'Required key "SignupState[email]" is missing from JSON.');
        assert(json.containsKey(r'phone'),
            'Required key "SignupState[phone]" is missing from JSON.');
        assert(json.containsKey(r'code_sent'),
            'Required key "SignupState[code_sent]" is missing from JSON.');
        assert(json[r'code_sent'] != null,
            'Required key "SignupState[code_sent]" has a null value in JSON.');
        return true;
      }());

      return SignupState(
        step: mapValueOfType<String>(json, r'step')!,
        email: mapValueOfType<String>(json, r'email'),
        phone: mapValueOfType<String>(json, r'phone'),
        codeSent: mapValueOfType<bool>(json, r'code_sent')!,
      );
    }
    return null;
  }

  static List<SignupState> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SignupState>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupState.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignupState> mapFromJson(dynamic json) {
    final map = <String, SignupState>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignupState.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignupState-objects as value to a dart map
  static Map<String, List<SignupState>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SignupState>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignupState.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'step',
    'email',
    'phone',
    'code_sent',
  };
}
