//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RegisterRequest {
  /// Returns a new [RegisterRequest] instance.
  RegisterRequest({
    required this.version,
    required this.sectionId,
    required this.planId,
    required this.issueInvoice,
  });

  int? version;

  String? sectionId;

  String? planId;

  bool issueInvoice;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RegisterRequest &&
          other.version == version &&
          other.sectionId == sectionId &&
          other.planId == planId &&
          other.issueInvoice == issueInvoice;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode) +
      (planId == null ? 0 : planId!.hashCode) +
      (issueInvoice.hashCode);

  @override
  String toString() =>
      'RegisterRequest[version=$version, sectionId=$sectionId, planId=$planId, issueInvoice=$issueInvoice]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    if (this.planId != null) {
      json[r'plan_id'] = this.planId;
    } else {
      json[r'plan_id'] = null;
    }
    json[r'issue_invoice'] = this.issueInvoice;
    return json;
  }

  /// Returns a new [RegisterRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RegisterRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "RegisterRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "RegisterRequest[section_id]" is missing from JSON.');
        assert(json.containsKey(r'plan_id'),
            'Required key "RegisterRequest[plan_id]" is missing from JSON.');
        assert(json.containsKey(r'issue_invoice'),
            'Required key "RegisterRequest[issue_invoice]" is missing from JSON.');
        assert(json[r'issue_invoice'] != null,
            'Required key "RegisterRequest[issue_invoice]" has a null value in JSON.');
        return true;
      }());

      return RegisterRequest(
        version: mapValueOfType<int>(json, r'version'),
        sectionId: mapValueOfType<String>(json, r'section_id'),
        planId: mapValueOfType<String>(json, r'plan_id'),
        issueInvoice: mapValueOfType<bool>(json, r'issue_invoice')!,
      );
    }
    return null;
  }

  static List<RegisterRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RegisterRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RegisterRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RegisterRequest> mapFromJson(dynamic json) {
    final map = <String, RegisterRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RegisterRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RegisterRequest-objects as value to a dart map
  static Map<String, List<RegisterRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RegisterRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RegisterRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'section_id',
    'plan_id',
    'issue_invoice',
  };
}
