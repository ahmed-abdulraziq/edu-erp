//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentFees {
  /// Returns a new [StudentFees] instance.
  StudentFees({
    required this.studentId,
    required this.yearId,
    required this.yearCode,
    required this.grade,
    required this.payer,
    required this.payerId,
    required this.isSaudi,
    required this.siblingRank,
    required this.siblingDiscount,
    required this.planId,
    required this.planLocked,
    this.plans = const [],
    this.discounts = const [],
    this.grantable = const [],
    this.installments = const [],
    required this.yearTotal,
  });

  String studentId;

  String yearId;

  String yearCode;

  LocalizedText grade;

  LocalizedText? payer;

  String? payerId;

  bool isSaudi;

  int siblingRank;

  LocalizedText? siblingDiscount;

  String? planId;

  bool planLocked;

  List<PlanChoice> plans;

  List<StudentDiscount> discounts;

  List<GrantableDiscount> grantable;

  List<StudentInstallment> installments;

  double yearTotal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentFees &&
          other.studentId == studentId &&
          other.yearId == yearId &&
          other.yearCode == yearCode &&
          other.grade == grade &&
          other.payer == payer &&
          other.payerId == payerId &&
          other.isSaudi == isSaudi &&
          other.siblingRank == siblingRank &&
          other.siblingDiscount == siblingDiscount &&
          other.planId == planId &&
          other.planLocked == planLocked &&
          _deepEquality.equals(other.plans, plans) &&
          _deepEquality.equals(other.discounts, discounts) &&
          _deepEquality.equals(other.grantable, grantable) &&
          _deepEquality.equals(other.installments, installments) &&
          other.yearTotal == yearTotal;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (yearId.hashCode) +
      (yearCode.hashCode) +
      (grade.hashCode) +
      (payer == null ? 0 : payer!.hashCode) +
      (payerId == null ? 0 : payerId!.hashCode) +
      (isSaudi.hashCode) +
      (siblingRank.hashCode) +
      (siblingDiscount == null ? 0 : siblingDiscount!.hashCode) +
      (planId == null ? 0 : planId!.hashCode) +
      (planLocked.hashCode) +
      (plans.hashCode) +
      (discounts.hashCode) +
      (grantable.hashCode) +
      (installments.hashCode) +
      (yearTotal.hashCode);

  @override
  String toString() =>
      'StudentFees[studentId=$studentId, yearId=$yearId, yearCode=$yearCode, grade=$grade, payer=$payer, payerId=$payerId, isSaudi=$isSaudi, siblingRank=$siblingRank, siblingDiscount=$siblingDiscount, planId=$planId, planLocked=$planLocked, plans=$plans, discounts=$discounts, grantable=$grantable, installments=$installments, yearTotal=$yearTotal]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'year_id'] = this.yearId;
    json[r'year_code'] = this.yearCode;
    json[r'grade'] = this.grade;
    if (this.payer != null) {
      json[r'payer'] = this.payer;
    } else {
      json[r'payer'] = null;
    }
    if (this.payerId != null) {
      json[r'payer_id'] = this.payerId;
    } else {
      json[r'payer_id'] = null;
    }
    json[r'is_saudi'] = this.isSaudi;
    json[r'sibling_rank'] = this.siblingRank;
    if (this.siblingDiscount != null) {
      json[r'sibling_discount'] = this.siblingDiscount;
    } else {
      json[r'sibling_discount'] = null;
    }
    if (this.planId != null) {
      json[r'plan_id'] = this.planId;
    } else {
      json[r'plan_id'] = null;
    }
    json[r'plan_locked'] = this.planLocked;
    json[r'plans'] = this.plans;
    json[r'discounts'] = this.discounts;
    json[r'grantable'] = this.grantable;
    json[r'installments'] = this.installments;
    json[r'year_total'] = this.yearTotal;
    return json;
  }

  /// Returns a new [StudentFees] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentFees? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "StudentFees[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "StudentFees[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'year_id'),
            'Required key "StudentFees[year_id]" is missing from JSON.');
        assert(json[r'year_id'] != null,
            'Required key "StudentFees[year_id]" has a null value in JSON.');
        assert(json.containsKey(r'year_code'),
            'Required key "StudentFees[year_code]" is missing from JSON.');
        assert(json[r'year_code'] != null,
            'Required key "StudentFees[year_code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "StudentFees[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "StudentFees[grade]" has a null value in JSON.');
        assert(json.containsKey(r'payer'),
            'Required key "StudentFees[payer]" is missing from JSON.');
        assert(json.containsKey(r'payer_id'),
            'Required key "StudentFees[payer_id]" is missing from JSON.');
        assert(json.containsKey(r'is_saudi'),
            'Required key "StudentFees[is_saudi]" is missing from JSON.');
        assert(json[r'is_saudi'] != null,
            'Required key "StudentFees[is_saudi]" has a null value in JSON.');
        assert(json.containsKey(r'sibling_rank'),
            'Required key "StudentFees[sibling_rank]" is missing from JSON.');
        assert(json[r'sibling_rank'] != null,
            'Required key "StudentFees[sibling_rank]" has a null value in JSON.');
        assert(json.containsKey(r'sibling_discount'),
            'Required key "StudentFees[sibling_discount]" is missing from JSON.');
        assert(json.containsKey(r'plan_id'),
            'Required key "StudentFees[plan_id]" is missing from JSON.');
        assert(json.containsKey(r'plan_locked'),
            'Required key "StudentFees[plan_locked]" is missing from JSON.');
        assert(json[r'plan_locked'] != null,
            'Required key "StudentFees[plan_locked]" has a null value in JSON.');
        assert(json.containsKey(r'plans'),
            'Required key "StudentFees[plans]" is missing from JSON.');
        assert(json[r'plans'] != null,
            'Required key "StudentFees[plans]" has a null value in JSON.');
        assert(json.containsKey(r'discounts'),
            'Required key "StudentFees[discounts]" is missing from JSON.');
        assert(json[r'discounts'] != null,
            'Required key "StudentFees[discounts]" has a null value in JSON.');
        assert(json.containsKey(r'grantable'),
            'Required key "StudentFees[grantable]" is missing from JSON.');
        assert(json[r'grantable'] != null,
            'Required key "StudentFees[grantable]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "StudentFees[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "StudentFees[installments]" has a null value in JSON.');
        assert(json.containsKey(r'year_total'),
            'Required key "StudentFees[year_total]" is missing from JSON.');
        assert(json[r'year_total'] != null,
            'Required key "StudentFees[year_total]" has a null value in JSON.');
        return true;
      }());

      return StudentFees(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        yearId: mapValueOfType<String>(json, r'year_id')!,
        yearCode: mapValueOfType<String>(json, r'year_code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        payer: LocalizedText.fromJson(json[r'payer']),
        payerId: mapValueOfType<String>(json, r'payer_id'),
        isSaudi: mapValueOfType<bool>(json, r'is_saudi')!,
        siblingRank: mapValueOfType<int>(json, r'sibling_rank')!,
        siblingDiscount: LocalizedText.fromJson(json[r'sibling_discount']),
        planId: mapValueOfType<String>(json, r'plan_id'),
        planLocked: mapValueOfType<bool>(json, r'plan_locked')!,
        plans: PlanChoice.listFromJson(json[r'plans']),
        discounts: StudentDiscount.listFromJson(json[r'discounts']),
        grantable: GrantableDiscount.listFromJson(json[r'grantable']),
        installments: StudentInstallment.listFromJson(json[r'installments']),
        yearTotal: mapValueOfType<double>(json, r'year_total')!,
      );
    }
    return null;
  }

  static List<StudentFees> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentFees>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentFees.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentFees> mapFromJson(dynamic json) {
    final map = <String, StudentFees>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentFees.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentFees-objects as value to a dart map
  static Map<String, List<StudentFees>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentFees>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentFees.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'year_id',
    'year_code',
    'grade',
    'payer',
    'payer_id',
    'is_saudi',
    'sibling_rank',
    'sibling_discount',
    'plan_id',
    'plan_locked',
    'plans',
    'discounts',
    'grantable',
    'installments',
    'year_total',
  };
}
