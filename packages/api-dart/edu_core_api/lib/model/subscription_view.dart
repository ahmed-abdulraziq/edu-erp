//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SubscriptionView {
  /// Returns a new [SubscriptionView] instance.
  SubscriptionView({
    required this.id,
    required this.coveredBy,
    required this.stage,
    required this.plan,
    required this.planName,
    required this.students,
    required this.periodStart,
    required this.periodEnd,
    required this.installments,
    required this.contracted,
    required this.leftGroup,
    required this.countedOn,
    required this.discountPercent,
    required this.discountReason,
    required this.studentUsage,
    required this.messages,
    required this.next,
    required this.card,
    required this.onlinePayment,
    this.schools = const [],
    this.invoices = const [],
  });

  String id;

  Payer? coveredBy;

  StageInfo stage;

  String plan;

  LocalizedText planName;

  double students;

  DateTime periodStart;

  DateTime periodEnd;

  int installments;

  bool contracted;

  bool leftGroup;

  DateTime? countedOn;

  double discountPercent;

  String? discountReason;

  UsageMeter studentUsage;

  UsageMeter messages;

  NextYear? next;

  SavedCardInfo? card;

  bool onlinePayment;

  List<SchoolShare> schools;

  List<BillItem> invoices;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SubscriptionView &&
          other.id == id &&
          other.coveredBy == coveredBy &&
          other.stage == stage &&
          other.plan == plan &&
          other.planName == planName &&
          other.students == students &&
          other.periodStart == periodStart &&
          other.periodEnd == periodEnd &&
          other.installments == installments &&
          other.contracted == contracted &&
          other.leftGroup == leftGroup &&
          other.countedOn == countedOn &&
          other.discountPercent == discountPercent &&
          other.discountReason == discountReason &&
          other.studentUsage == studentUsage &&
          other.messages == messages &&
          other.next == next &&
          other.card == card &&
          other.onlinePayment == onlinePayment &&
          _deepEquality.equals(other.schools, schools) &&
          _deepEquality.equals(other.invoices, invoices);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (coveredBy == null ? 0 : coveredBy!.hashCode) +
      (stage.hashCode) +
      (plan.hashCode) +
      (planName.hashCode) +
      (students.hashCode) +
      (periodStart.hashCode) +
      (periodEnd.hashCode) +
      (installments.hashCode) +
      (contracted.hashCode) +
      (leftGroup.hashCode) +
      (countedOn == null ? 0 : countedOn!.hashCode) +
      (discountPercent.hashCode) +
      (discountReason == null ? 0 : discountReason!.hashCode) +
      (studentUsage.hashCode) +
      (messages.hashCode) +
      (next == null ? 0 : next!.hashCode) +
      (card == null ? 0 : card!.hashCode) +
      (onlinePayment.hashCode) +
      (schools.hashCode) +
      (invoices.hashCode);

  @override
  String toString() =>
      'SubscriptionView[id=$id, coveredBy=$coveredBy, stage=$stage, plan=$plan, planName=$planName, students=$students, periodStart=$periodStart, periodEnd=$periodEnd, installments=$installments, contracted=$contracted, leftGroup=$leftGroup, countedOn=$countedOn, discountPercent=$discountPercent, discountReason=$discountReason, studentUsage=$studentUsage, messages=$messages, next=$next, card=$card, onlinePayment=$onlinePayment, schools=$schools, invoices=$invoices]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    if (this.coveredBy != null) {
      json[r'covered_by'] = this.coveredBy;
    } else {
      json[r'covered_by'] = null;
    }
    json[r'stage'] = this.stage;
    json[r'plan'] = this.plan;
    json[r'plan_name'] = this.planName;
    json[r'students'] = this.students;
    json[r'period_start'] = _dateFormatter.format(this.periodStart);
    json[r'period_end'] = _dateFormatter.format(this.periodEnd);
    json[r'installments'] = this.installments;
    json[r'contracted'] = this.contracted;
    json[r'left_group'] = this.leftGroup;
    if (this.countedOn != null) {
      json[r'counted_on'] = _dateFormatter.format(this.countedOn!);
    } else {
      json[r'counted_on'] = null;
    }
    json[r'discount_percent'] = this.discountPercent;
    if (this.discountReason != null) {
      json[r'discount_reason'] = this.discountReason;
    } else {
      json[r'discount_reason'] = null;
    }
    json[r'student_usage'] = this.studentUsage;
    json[r'messages'] = this.messages;
    if (this.next != null) {
      json[r'next'] = this.next;
    } else {
      json[r'next'] = null;
    }
    if (this.card != null) {
      json[r'card'] = this.card;
    } else {
      json[r'card'] = null;
    }
    json[r'online_payment'] = this.onlinePayment;
    json[r'schools'] = this.schools;
    json[r'invoices'] = this.invoices;
    return json;
  }

  /// Returns a new [SubscriptionView] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SubscriptionView? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "SubscriptionView[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "SubscriptionView[id]" has a null value in JSON.');
        assert(json.containsKey(r'covered_by'),
            'Required key "SubscriptionView[covered_by]" is missing from JSON.');
        assert(json.containsKey(r'stage'),
            'Required key "SubscriptionView[stage]" is missing from JSON.');
        assert(json[r'stage'] != null,
            'Required key "SubscriptionView[stage]" has a null value in JSON.');
        assert(json.containsKey(r'plan'),
            'Required key "SubscriptionView[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "SubscriptionView[plan]" has a null value in JSON.');
        assert(json.containsKey(r'plan_name'),
            'Required key "SubscriptionView[plan_name]" is missing from JSON.');
        assert(json[r'plan_name'] != null,
            'Required key "SubscriptionView[plan_name]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "SubscriptionView[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "SubscriptionView[students]" has a null value in JSON.');
        assert(json.containsKey(r'period_start'),
            'Required key "SubscriptionView[period_start]" is missing from JSON.');
        assert(json[r'period_start'] != null,
            'Required key "SubscriptionView[period_start]" has a null value in JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "SubscriptionView[period_end]" is missing from JSON.');
        assert(json[r'period_end'] != null,
            'Required key "SubscriptionView[period_end]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "SubscriptionView[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "SubscriptionView[installments]" has a null value in JSON.');
        assert(json.containsKey(r'contracted'),
            'Required key "SubscriptionView[contracted]" is missing from JSON.');
        assert(json[r'contracted'] != null,
            'Required key "SubscriptionView[contracted]" has a null value in JSON.');
        assert(json.containsKey(r'left_group'),
            'Required key "SubscriptionView[left_group]" is missing from JSON.');
        assert(json[r'left_group'] != null,
            'Required key "SubscriptionView[left_group]" has a null value in JSON.');
        assert(json.containsKey(r'counted_on'),
            'Required key "SubscriptionView[counted_on]" is missing from JSON.');
        assert(json.containsKey(r'discount_percent'),
            'Required key "SubscriptionView[discount_percent]" is missing from JSON.');
        assert(json[r'discount_percent'] != null,
            'Required key "SubscriptionView[discount_percent]" has a null value in JSON.');
        assert(json.containsKey(r'discount_reason'),
            'Required key "SubscriptionView[discount_reason]" is missing from JSON.');
        assert(json.containsKey(r'student_usage'),
            'Required key "SubscriptionView[student_usage]" is missing from JSON.');
        assert(json[r'student_usage'] != null,
            'Required key "SubscriptionView[student_usage]" has a null value in JSON.');
        assert(json.containsKey(r'messages'),
            'Required key "SubscriptionView[messages]" is missing from JSON.');
        assert(json[r'messages'] != null,
            'Required key "SubscriptionView[messages]" has a null value in JSON.');
        assert(json.containsKey(r'next'),
            'Required key "SubscriptionView[next]" is missing from JSON.');
        assert(json.containsKey(r'card'),
            'Required key "SubscriptionView[card]" is missing from JSON.');
        assert(json.containsKey(r'online_payment'),
            'Required key "SubscriptionView[online_payment]" is missing from JSON.');
        assert(json[r'online_payment'] != null,
            'Required key "SubscriptionView[online_payment]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "SubscriptionView[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "SubscriptionView[schools]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "SubscriptionView[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "SubscriptionView[invoices]" has a null value in JSON.');
        return true;
      }());

      return SubscriptionView(
        id: mapValueOfType<String>(json, r'id')!,
        coveredBy: Payer.fromJson(json[r'covered_by']),
        stage: StageInfo.fromJson(json[r'stage'])!,
        plan: mapValueOfType<String>(json, r'plan')!,
        planName: LocalizedText.fromJson(json[r'plan_name'])!,
        students: mapValueOfType<double>(json, r'students')!,
        periodStart: mapDateTime(json, r'period_start', r'')!,
        periodEnd: mapDateTime(json, r'period_end', r'')!,
        installments: mapValueOfType<int>(json, r'installments')!,
        contracted: mapValueOfType<bool>(json, r'contracted')!,
        leftGroup: mapValueOfType<bool>(json, r'left_group')!,
        countedOn: mapDateTime(json, r'counted_on', r''),
        discountPercent: mapValueOfType<double>(json, r'discount_percent')!,
        discountReason: mapValueOfType<String>(json, r'discount_reason'),
        studentUsage: UsageMeter.fromJson(json[r'student_usage'])!,
        messages: UsageMeter.fromJson(json[r'messages'])!,
        next: NextYear.fromJson(json[r'next']),
        card: SavedCardInfo.fromJson(json[r'card']),
        onlinePayment: mapValueOfType<bool>(json, r'online_payment')!,
        schools: SchoolShare.listFromJson(json[r'schools']),
        invoices: BillItem.listFromJson(json[r'invoices']),
      );
    }
    return null;
  }

  static List<SubscriptionView> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SubscriptionView>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SubscriptionView.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SubscriptionView> mapFromJson(dynamic json) {
    final map = <String, SubscriptionView>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SubscriptionView.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SubscriptionView-objects as value to a dart map
  static Map<String, List<SubscriptionView>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SubscriptionView>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SubscriptionView.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'covered_by',
    'stage',
    'plan',
    'plan_name',
    'students',
    'period_start',
    'period_end',
    'installments',
    'contracted',
    'left_group',
    'counted_on',
    'discount_percent',
    'discount_reason',
    'student_usage',
    'messages',
    'next',
    'card',
    'online_payment',
    'schools',
    'invoices',
  };
}
