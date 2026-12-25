//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StartSignupRequest {
  /// Returns a new [StartSignupRequest] instance.
  StartSignupRequest({
    required this.schoolName,
    required this.commercialRegistration,
    required this.students,
    required this.adminName,
    required this.email,
    required this.phone,
    required this.locale,
    required this.termsVersion,
    required this.proof,
  });

  LocalizedText? schoolName;

  String? commercialRegistration;

  int? students;

  String? adminName;

  String? email;

  String? phone;

  String? locale;

  String? termsVersion;

  ProofAnswer? proof;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StartSignupRequest &&
          other.schoolName == schoolName &&
          other.commercialRegistration == commercialRegistration &&
          other.students == students &&
          other.adminName == adminName &&
          other.email == email &&
          other.phone == phone &&
          other.locale == locale &&
          other.termsVersion == termsVersion &&
          other.proof == proof;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schoolName == null ? 0 : schoolName!.hashCode) +
      (commercialRegistration == null ? 0 : commercialRegistration!.hashCode) +
      (students == null ? 0 : students!.hashCode) +
      (adminName == null ? 0 : adminName!.hashCode) +
      (email == null ? 0 : email!.hashCode) +
      (phone == null ? 0 : phone!.hashCode) +
      (locale == null ? 0 : locale!.hashCode) +
      (termsVersion == null ? 0 : termsVersion!.hashCode) +
      (proof == null ? 0 : proof!.hashCode);

  @override
  String toString() =>
      'StartSignupRequest[schoolName=$schoolName, commercialRegistration=$commercialRegistration, students=$students, adminName=$adminName, email=$email, phone=$phone, locale=$locale, termsVersion=$termsVersion, proof=$proof]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.schoolName != null) {
      json[r'school_name'] = this.schoolName;
    } else {
      json[r'school_name'] = null;
    }
    if (this.commercialRegistration != null) {
      json[r'commercial_registration'] = this.commercialRegistration;
    } else {
      json[r'commercial_registration'] = null;
    }
    if (this.students != null) {
      json[r'students'] = this.students;
    } else {
      json[r'students'] = null;
    }
    if (this.adminName != null) {
      json[r'admin_name'] = this.adminName;
    } else {
      json[r'admin_name'] = null;
    }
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
    if (this.locale != null) {
      json[r'locale'] = this.locale;
    } else {
      json[r'locale'] = null;
    }
    if (this.termsVersion != null) {
      json[r'terms_version'] = this.termsVersion;
    } else {
      json[r'terms_version'] = null;
    }
    if (this.proof != null) {
      json[r'proof'] = this.proof;
    } else {
      json[r'proof'] = null;
    }
    return json;
  }

  /// Returns a new [StartSignupRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StartSignupRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school_name'),
            'Required key "StartSignupRequest[school_name]" is missing from JSON.');
        assert(json.containsKey(r'commercial_registration'),
            'Required key "StartSignupRequest[commercial_registration]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "StartSignupRequest[students]" is missing from JSON.');
        assert(json.containsKey(r'admin_name'),
            'Required key "StartSignupRequest[admin_name]" is missing from JSON.');
        assert(json.containsKey(r'email'),
            'Required key "StartSignupRequest[email]" is missing from JSON.');
        assert(json.containsKey(r'phone'),
            'Required key "StartSignupRequest[phone]" is missing from JSON.');
        assert(json.containsKey(r'locale'),
            'Required key "StartSignupRequest[locale]" is missing from JSON.');
        assert(json.containsKey(r'terms_version'),
            'Required key "StartSignupRequest[terms_version]" is missing from JSON.');
        assert(json.containsKey(r'proof'),
            'Required key "StartSignupRequest[proof]" is missing from JSON.');
        return true;
      }());

      return StartSignupRequest(
        schoolName: LocalizedText.fromJson(json[r'school_name']),
        commercialRegistration:
            mapValueOfType<String>(json, r'commercial_registration'),
        students: mapValueOfType<int>(json, r'students'),
        adminName: mapValueOfType<String>(json, r'admin_name'),
        email: mapValueOfType<String>(json, r'email'),
        phone: mapValueOfType<String>(json, r'phone'),
        locale: mapValueOfType<String>(json, r'locale'),
        termsVersion: mapValueOfType<String>(json, r'terms_version'),
        proof: ProofAnswer.fromJson(json[r'proof']),
      );
    }
    return null;
  }

  static List<StartSignupRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StartSignupRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StartSignupRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StartSignupRequest> mapFromJson(dynamic json) {
    final map = <String, StartSignupRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StartSignupRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StartSignupRequest-objects as value to a dart map
  static Map<String, List<StartSignupRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StartSignupRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StartSignupRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school_name',
    'commercial_registration',
    'students',
    'admin_name',
    'email',
    'phone',
    'locale',
    'terms_version',
    'proof',
  };
}
