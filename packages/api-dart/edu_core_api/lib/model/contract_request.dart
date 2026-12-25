//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ContractRequest {
  /// Returns a new [ContractRequest] instance.
  ContractRequest({
    required this.plan,
    required this.students,
    required this.startsOn,
    required this.termYears,
    required this.installments,
    required this.assistedSetup,
    required this.discountKind,
    required this.discountPercent,
    required this.discountReason,
    required this.approvedBy,
    required this.documentRef,
  });

  String? plan;

  double students;

  DateTime startsOn;

  int termYears;

  int installments;

  bool assistedSetup;

  String? discountKind;

  double? discountPercent;

  String? discountReason;

  String? approvedBy;

  String? documentRef;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContractRequest &&
          other.plan == plan &&
          other.students == students &&
          other.startsOn == startsOn &&
          other.termYears == termYears &&
          other.installments == installments &&
          other.assistedSetup == assistedSetup &&
          other.discountKind == discountKind &&
          other.discountPercent == discountPercent &&
          other.discountReason == discountReason &&
          other.approvedBy == approvedBy &&
          other.documentRef == documentRef;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (plan == null ? 0 : plan!.hashCode) +
      (students.hashCode) +
      (startsOn.hashCode) +
      (termYears.hashCode) +
      (installments.hashCode) +
      (assistedSetup.hashCode) +
      (discountKind == null ? 0 : discountKind!.hashCode) +
      (discountPercent == null ? 0 : discountPercent!.hashCode) +
      (discountReason == null ? 0 : discountReason!.hashCode) +
      (approvedBy == null ? 0 : approvedBy!.hashCode) +
      (documentRef == null ? 0 : documentRef!.hashCode);

  @override
  String toString() =>
      'ContractRequest[plan=$plan, students=$students, startsOn=$startsOn, termYears=$termYears, installments=$installments, assistedSetup=$assistedSetup, discountKind=$discountKind, discountPercent=$discountPercent, discountReason=$discountReason, approvedBy=$approvedBy, documentRef=$documentRef]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.plan != null) {
      json[r'plan'] = this.plan;
    } else {
      json[r'plan'] = null;
    }
    json[r'students'] = this.students;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'term_years'] = this.termYears;
    json[r'installments'] = this.installments;
    json[r'assisted_setup'] = this.assistedSetup;
    if (this.discountKind != null) {
      json[r'discount_kind'] = this.discountKind;
    } else {
      json[r'discount_kind'] = null;
    }
    if (this.discountPercent != null) {
      json[r'discount_percent'] = this.discountPercent;
    } else {
      json[r'discount_percent'] = null;
    }
    if (this.discountReason != null) {
      json[r'discount_reason'] = this.discountReason;
    } else {
      json[r'discount_reason'] = null;
    }
    if (this.approvedBy != null) {
      json[r'approved_by'] = this.approvedBy;
    } else {
      json[r'approved_by'] = null;
    }
    if (this.documentRef != null) {
      json[r'document_ref'] = this.documentRef;
    } else {
      json[r'document_ref'] = null;
    }
    return json;
  }

  /// Returns a new [ContractRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ContractRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'plan'),
            'Required key "ContractRequest[plan]" is missing from JSON.');
        assert(json.containsKey(r'students'),
            'Required key "ContractRequest[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "ContractRequest[students]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "ContractRequest[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "ContractRequest[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'term_years'),
            'Required key "ContractRequest[term_years]" is missing from JSON.');
        assert(json[r'term_years'] != null,
            'Required key "ContractRequest[term_years]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "ContractRequest[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "ContractRequest[installments]" has a null value in JSON.');
        assert(json.containsKey(r'assisted_setup'),
            'Required key "ContractRequest[assisted_setup]" is missing from JSON.');
        assert(json[r'assisted_setup'] != null,
            'Required key "ContractRequest[assisted_setup]" has a null value in JSON.');
        assert(json.containsKey(r'discount_kind'),
            'Required key "ContractRequest[discount_kind]" is missing from JSON.');
        assert(json.containsKey(r'discount_percent'),
            'Required key "ContractRequest[discount_percent]" is missing from JSON.');
        assert(json.containsKey(r'discount_reason'),
            'Required key "ContractRequest[discount_reason]" is missing from JSON.');
        assert(json.containsKey(r'approved_by'),
            'Required key "ContractRequest[approved_by]" is missing from JSON.');
        assert(json.containsKey(r'document_ref'),
            'Required key "ContractRequest[document_ref]" is missing from JSON.');
        return true;
      }());

      return ContractRequest(
        plan: mapValueOfType<String>(json, r'plan'),
        students: mapValueOfType<double>(json, r'students')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        termYears: mapValueOfType<int>(json, r'term_years')!,
        installments: mapValueOfType<int>(json, r'installments')!,
        assistedSetup: mapValueOfType<bool>(json, r'assisted_setup')!,
        discountKind: mapValueOfType<String>(json, r'discount_kind'),
        discountPercent: mapValueOfType<double>(json, r'discount_percent'),
        discountReason: mapValueOfType<String>(json, r'discount_reason'),
        approvedBy: mapValueOfType<String>(json, r'approved_by'),
        documentRef: mapValueOfType<String>(json, r'document_ref'),
      );
    }
    return null;
  }

  static List<ContractRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ContractRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ContractRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ContractRequest> mapFromJson(dynamic json) {
    final map = <String, ContractRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ContractRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ContractRequest-objects as value to a dart map
  static Map<String, List<ContractRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ContractRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ContractRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'plan',
    'students',
    'starts_on',
    'term_years',
    'installments',
    'assisted_setup',
    'discount_kind',
    'discount_percent',
    'discount_reason',
    'approved_by',
    'document_ref',
  };
}
