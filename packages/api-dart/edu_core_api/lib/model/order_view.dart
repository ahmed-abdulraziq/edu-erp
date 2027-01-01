//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OrderView {
  /// Returns a new [OrderView] instance.
  OrderView({
    required this.id,
    required this.number,
    required this.plan,
    required this.planName,
    required this.students,
    required this.termYears,
    required this.installments,
    required this.amount,
    required this.placedOn,
    required this.validUntil,
    required this.sadad,
  });

  String id;

  String number;

  String plan;

  LocalizedText planName;

  int students;

  int termYears;

  int installments;

  double amount;

  DateTime placedOn;

  DateTime validUntil;

  SadadInfo? sadad;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OrderView &&
          other.id == id &&
          other.number == number &&
          other.plan == plan &&
          other.planName == planName &&
          other.students == students &&
          other.termYears == termYears &&
          other.installments == installments &&
          other.amount == amount &&
          other.placedOn == placedOn &&
          other.validUntil == validUntil &&
          other.sadad == sadad;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (plan.hashCode) +
      (planName.hashCode) +
      (students.hashCode) +
      (termYears.hashCode) +
      (installments.hashCode) +
      (amount.hashCode) +
      (placedOn.hashCode) +
      (validUntil.hashCode) +
      (sadad == null ? 0 : sadad!.hashCode);

  @override
  String toString() =>
      'OrderView[id=$id, number=$number, plan=$plan, planName=$planName, students=$students, termYears=$termYears, installments=$installments, amount=$amount, placedOn=$placedOn, validUntil=$validUntil, sadad=$sadad]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'plan'] = this.plan;
    json[r'plan_name'] = this.planName;
    json[r'students'] = this.students;
    json[r'term_years'] = this.termYears;
    json[r'installments'] = this.installments;
    json[r'amount'] = this.amount;
    json[r'placed_on'] = _dateFormatter.format(this.placedOn);
    json[r'valid_until'] = _dateFormatter.format(this.validUntil);
    if (this.sadad != null) {
      json[r'sadad'] = this.sadad;
    } else {
      json[r'sadad'] = null;
    }
    return json;
  }

  /// Returns a new [OrderView] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OrderView? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "OrderView[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "OrderView[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "OrderView[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "OrderView[number]" has a null value in JSON.');
        assert(json.containsKey(r'plan'),
            'Required key "OrderView[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "OrderView[plan]" has a null value in JSON.');
        assert(json.containsKey(r'plan_name'),
            'Required key "OrderView[plan_name]" is missing from JSON.');
        assert(json[r'plan_name'] != null,
            'Required key "OrderView[plan_name]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "OrderView[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "OrderView[students]" has a null value in JSON.');
        assert(json.containsKey(r'term_years'),
            'Required key "OrderView[term_years]" is missing from JSON.');
        assert(json[r'term_years'] != null,
            'Required key "OrderView[term_years]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "OrderView[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "OrderView[installments]" has a null value in JSON.');
        assert(json.containsKey(r'amount'),
            'Required key "OrderView[amount]" is missing from JSON.');
        assert(json[r'amount'] != null,
            'Required key "OrderView[amount]" has a null value in JSON.');
        assert(json.containsKey(r'placed_on'),
            'Required key "OrderView[placed_on]" is missing from JSON.');
        assert(json[r'placed_on'] != null,
            'Required key "OrderView[placed_on]" has a null value in JSON.');
        assert(json.containsKey(r'valid_until'),
            'Required key "OrderView[valid_until]" is missing from JSON.');
        assert(json[r'valid_until'] != null,
            'Required key "OrderView[valid_until]" has a null value in JSON.');
        assert(json.containsKey(r'sadad'),
            'Required key "OrderView[sadad]" is missing from JSON.');
        return true;
      }());

      return OrderView(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        plan: mapValueOfType<String>(json, r'plan')!,
        planName: LocalizedText.fromJson(json[r'plan_name'])!,
        students: mapValueOfType<int>(json, r'students')!,
        termYears: mapValueOfType<int>(json, r'term_years')!,
        installments: mapValueOfType<int>(json, r'installments')!,
        amount: mapValueOfType<double>(json, r'amount')!,
        placedOn: mapDateTime(json, r'placed_on', r'')!,
        validUntil: mapDateTime(json, r'valid_until', r'')!,
        sadad: SadadInfo.fromJson(json[r'sadad']),
      );
    }
    return null;
  }

  static List<OrderView> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OrderView>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OrderView.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OrderView> mapFromJson(dynamic json) {
    final map = <String, OrderView>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OrderView.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OrderView-objects as value to a dart map
  static Map<String, List<OrderView>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OrderView>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OrderView.listFromJson(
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
    'number',
    'plan',
    'plan_name',
    'students',
    'term_years',
    'installments',
    'amount',
    'placed_on',
    'valid_until',
    'sadad',
  };
}
