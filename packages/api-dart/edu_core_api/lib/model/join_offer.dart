//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class JoinOffer {
  /// Returns a new [JoinOffer] instance.
  JoinOffer({
    required this.students,
    required this.totalBefore,
    required this.totalAfter,
    required this.monthsLeft,
    required this.net,
    required this.tax,
    required this.total,
  });

  double students;

  double totalBefore;

  double totalAfter;

  int monthsLeft;

  double net;

  double tax;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is JoinOffer &&
          other.students == students &&
          other.totalBefore == totalBefore &&
          other.totalAfter == totalAfter &&
          other.monthsLeft == monthsLeft &&
          other.net == net &&
          other.tax == tax &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (students.hashCode) +
      (totalBefore.hashCode) +
      (totalAfter.hashCode) +
      (monthsLeft.hashCode) +
      (net.hashCode) +
      (tax.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'JoinOffer[students=$students, totalBefore=$totalBefore, totalAfter=$totalAfter, monthsLeft=$monthsLeft, net=$net, tax=$tax, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'students'] = this.students;
    json[r'total_before'] = this.totalBefore;
    json[r'total_after'] = this.totalAfter;
    json[r'months_left'] = this.monthsLeft;
    json[r'net'] = this.net;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [JoinOffer] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static JoinOffer? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'students'),
            'Required key "JoinOffer[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "JoinOffer[students]" has a null value in JSON.');
        assert(json.containsKey(r'total_before'),
            'Required key "JoinOffer[total_before]" is missing from JSON.');
        assert(json[r'total_before'] != null,
            'Required key "JoinOffer[total_before]" has a null value in JSON.');
        assert(json.containsKey(r'total_after'),
            'Required key "JoinOffer[total_after]" is missing from JSON.');
        assert(json[r'total_after'] != null,
            'Required key "JoinOffer[total_after]" has a null value in JSON.');
        assert(json.containsKey(r'months_left'),
            'Required key "JoinOffer[months_left]" is missing from JSON.');
        assert(json[r'months_left'] != null,
            'Required key "JoinOffer[months_left]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "JoinOffer[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "JoinOffer[net]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "JoinOffer[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "JoinOffer[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "JoinOffer[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "JoinOffer[total]" has a null value in JSON.');
        return true;
      }());

      return JoinOffer(
        students: mapValueOfType<double>(json, r'students')!,
        totalBefore: mapValueOfType<double>(json, r'total_before')!,
        totalAfter: mapValueOfType<double>(json, r'total_after')!,
        monthsLeft: mapValueOfType<int>(json, r'months_left')!,
        net: mapValueOfType<double>(json, r'net')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<JoinOffer> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <JoinOffer>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = JoinOffer.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, JoinOffer> mapFromJson(dynamic json) {
    final map = <String, JoinOffer>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = JoinOffer.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of JoinOffer-objects as value to a dart map
  static Map<String, List<JoinOffer>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<JoinOffer>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = JoinOffer.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'students',
    'total_before',
    'total_after',
    'months_left',
    'net',
    'tax',
    'total',
  };
}
