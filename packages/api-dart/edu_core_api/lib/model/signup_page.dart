//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SignupPage {
  /// Returns a new [SignupPage] instance.
  SignupPage({
    required this.challenge,
    required this.termsVersion,
    required this.trialDays,
    required this.trialStudents,
  });

  ProofChallenge challenge;

  String termsVersion;

  int trialDays;

  int trialStudents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SignupPage &&
          other.challenge == challenge &&
          other.termsVersion == termsVersion &&
          other.trialDays == trialDays &&
          other.trialStudents == trialStudents;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (challenge.hashCode) +
      (termsVersion.hashCode) +
      (trialDays.hashCode) +
      (trialStudents.hashCode);

  @override
  String toString() =>
      'SignupPage[challenge=$challenge, termsVersion=$termsVersion, trialDays=$trialDays, trialStudents=$trialStudents]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'challenge'] = this.challenge;
    json[r'terms_version'] = this.termsVersion;
    json[r'trial_days'] = this.trialDays;
    json[r'trial_students'] = this.trialStudents;
    return json;
  }

  /// Returns a new [SignupPage] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SignupPage? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'challenge'),
            'Required key "SignupPage[challenge]" is missing from JSON.');
        assert(json[r'challenge'] != null,
            'Required key "SignupPage[challenge]" has a null value in JSON.');
        assert(json.containsKey(r'terms_version'),
            'Required key "SignupPage[terms_version]" is missing from JSON.');
        assert(json[r'terms_version'] != null,
            'Required key "SignupPage[terms_version]" has a null value in JSON.');
        assert(json.containsKey(r'trial_days'),
            'Required key "SignupPage[trial_days]" is missing from JSON.');
        assert(json[r'trial_days'] != null,
            'Required key "SignupPage[trial_days]" has a null value in JSON.');
        assert(json.containsKey(r'trial_students'),
            'Required key "SignupPage[trial_students]" is missing from JSON.');
        assert(json[r'trial_students'] != null,
            'Required key "SignupPage[trial_students]" has a null value in JSON.');
        return true;
      }());

      return SignupPage(
        challenge: ProofChallenge.fromJson(json[r'challenge'])!,
        termsVersion: mapValueOfType<String>(json, r'terms_version')!,
        trialDays: mapValueOfType<int>(json, r'trial_days')!,
        trialStudents: mapValueOfType<int>(json, r'trial_students')!,
      );
    }
    return null;
  }

  static List<SignupPage> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SignupPage>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SignupPage.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SignupPage> mapFromJson(dynamic json) {
    final map = <String, SignupPage>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SignupPage.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SignupPage-objects as value to a dart map
  static Map<String, List<SignupPage>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SignupPage>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SignupPage.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'challenge',
    'terms_version',
    'trial_days',
    'trial_students',
  };
}
