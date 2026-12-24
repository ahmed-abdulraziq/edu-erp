//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CodeRequest {
  /// Returns a new [CodeRequest] instance.
  CodeRequest({
    required this.phone,
    required this.locale,
    required this.proof,
  });

  String? phone;

  String? locale;

  ProofAnswer? proof;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CodeRequest &&
          other.phone == phone &&
          other.locale == locale &&
          other.proof == proof;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (phone == null ? 0 : phone!.hashCode) +
      (locale == null ? 0 : locale!.hashCode) +
      (proof == null ? 0 : proof!.hashCode);

  @override
  String toString() =>
      'CodeRequest[phone=$phone, locale=$locale, proof=$proof]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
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
    if (this.proof != null) {
      json[r'proof'] = this.proof;
    } else {
      json[r'proof'] = null;
    }
    return json;
  }

  /// Returns a new [CodeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CodeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'phone'),
            'Required key "CodeRequest[phone]" is missing from JSON.');
        assert(json.containsKey(r'locale'),
            'Required key "CodeRequest[locale]" is missing from JSON.');
        assert(json.containsKey(r'proof'),
            'Required key "CodeRequest[proof]" is missing from JSON.');
        return true;
      }());

      return CodeRequest(
        phone: mapValueOfType<String>(json, r'phone'),
        locale: mapValueOfType<String>(json, r'locale'),
        proof: ProofAnswer.fromJson(json[r'proof']),
      );
    }
    return null;
  }

  static List<CodeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CodeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CodeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CodeRequest> mapFromJson(dynamic json) {
    final map = <String, CodeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CodeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CodeRequest-objects as value to a dart map
  static Map<String, List<CodeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CodeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CodeRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'phone',
    'locale',
    'proof',
  };
}
