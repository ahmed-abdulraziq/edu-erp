//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NextYear {
  /// Returns a new [NextYear] instance.
  NextYear({
    required this.renews,
    required this.on_,
    required this.plan,
    required this.planName,
    required this.students,
    required this.net,
    required this.discountPercent,
    required this.invoiced,
  });

  bool renews;

  DateTime on_;

  String plan;

  LocalizedText planName;

  double students;

  double net;

  double discountPercent;

  bool invoiced;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NextYear &&
          other.renews == renews &&
          other.on_ == on_ &&
          other.plan == plan &&
          other.planName == planName &&
          other.students == students &&
          other.net == net &&
          other.discountPercent == discountPercent &&
          other.invoiced == invoiced;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (renews.hashCode) +
      (on_.hashCode) +
      (plan.hashCode) +
      (planName.hashCode) +
      (students.hashCode) +
      (net.hashCode) +
      (discountPercent.hashCode) +
      (invoiced.hashCode);

  @override
  String toString() =>
      'NextYear[renews=$renews, on_=$on_, plan=$plan, planName=$planName, students=$students, net=$net, discountPercent=$discountPercent, invoiced=$invoiced]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'renews'] = this.renews;
    json[r'on'] = _dateFormatter.format(this.on_);
    json[r'plan'] = this.plan;
    json[r'plan_name'] = this.planName;
    json[r'students'] = this.students;
    json[r'net'] = this.net;
    json[r'discount_percent'] = this.discountPercent;
    json[r'invoiced'] = this.invoiced;
    return json;
  }

  /// Returns a new [NextYear] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NextYear? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'renews'),
            'Required key "NextYear[renews]" is missing from JSON.');
        assert(json[r'renews'] != null,
            'Required key "NextYear[renews]" has a null value in JSON.');
        assert(json.containsKey(r'on'),
            'Required key "NextYear[on]" is missing from JSON.');
        assert(json[r'on'] != null,
            'Required key "NextYear[on]" has a null value in JSON.');
        assert(json.containsKey(r'plan'),
            'Required key "NextYear[plan]" is missing from JSON.');
        assert(json[r'plan'] != null,
            'Required key "NextYear[plan]" has a null value in JSON.');
        assert(json.containsKey(r'plan_name'),
            'Required key "NextYear[plan_name]" is missing from JSON.');
        assert(json[r'plan_name'] != null,
            'Required key "NextYear[plan_name]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "NextYear[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "NextYear[students]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "NextYear[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "NextYear[net]" has a null value in JSON.');
        assert(json.containsKey(r'discount_percent'),
            'Required key "NextYear[discount_percent]" is missing from JSON.');
        assert(json[r'discount_percent'] != null,
            'Required key "NextYear[discount_percent]" has a null value in JSON.');
        assert(json.containsKey(r'invoiced'),
            'Required key "NextYear[invoiced]" is missing from JSON.');
        assert(json[r'invoiced'] != null,
            'Required key "NextYear[invoiced]" has a null value in JSON.');
        return true;
      }());

      return NextYear(
        renews: mapValueOfType<bool>(json, r'renews')!,
        on_: mapDateTime(json, r'on', r'')!,
        plan: mapValueOfType<String>(json, r'plan')!,
        planName: LocalizedText.fromJson(json[r'plan_name'])!,
        students: mapValueOfType<double>(json, r'students')!,
        net: mapValueOfType<double>(json, r'net')!,
        discountPercent: mapValueOfType<double>(json, r'discount_percent')!,
        invoiced: mapValueOfType<bool>(json, r'invoiced')!,
      );
    }
    return null;
  }

  static List<NextYear> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NextYear>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NextYear.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NextYear> mapFromJson(dynamic json) {
    final map = <String, NextYear>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NextYear.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NextYear-objects as value to a dart map
  static Map<String, List<NextYear>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NextYear>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NextYear.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'renews',
    'on',
    'plan',
    'plan_name',
    'students',
    'net',
    'discount_percent',
    'invoiced',
  };
}
