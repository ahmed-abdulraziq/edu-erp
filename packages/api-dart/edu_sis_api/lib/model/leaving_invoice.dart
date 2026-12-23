//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class LeavingInvoice {
  /// Returns a new [LeavingInvoice] instance.
  LeavingInvoice({
    required this.dueOn,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.problem,
  });

  DateTime dueOn;

  double subtotal;

  double tax;

  double total;

  String? problem;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is LeavingInvoice &&
          other.dueOn == dueOn &&
          other.subtotal == subtotal &&
          other.tax == tax &&
          other.total == total &&
          other.problem == problem;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (dueOn.hashCode) +
      (subtotal.hashCode) +
      (tax.hashCode) +
      (total.hashCode) +
      (problem == null ? 0 : problem!.hashCode);

  @override
  String toString() =>
      'LeavingInvoice[dueOn=$dueOn, subtotal=$subtotal, tax=$tax, total=$total, problem=$problem]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'subtotal'] = this.subtotal;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    if (this.problem != null) {
      json[r'problem'] = this.problem;
    } else {
      json[r'problem'] = null;
    }
    return json;
  }

  /// Returns a new [LeavingInvoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static LeavingInvoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'due_on'),
            'Required key "LeavingInvoice[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "LeavingInvoice[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "LeavingInvoice[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "LeavingInvoice[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "LeavingInvoice[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "LeavingInvoice[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "LeavingInvoice[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "LeavingInvoice[total]" has a null value in JSON.');
        assert(json.containsKey(r'problem'),
            'Required key "LeavingInvoice[problem]" is missing from JSON.');
        return true;
      }());

      return LeavingInvoice(
        dueOn: mapDateTime(json, r'due_on', r'')!,
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
        problem: mapValueOfType<String>(json, r'problem'),
      );
    }
    return null;
  }

  static List<LeavingInvoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <LeavingInvoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = LeavingInvoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, LeavingInvoice> mapFromJson(dynamic json) {
    final map = <String, LeavingInvoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = LeavingInvoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of LeavingInvoice-objects as value to a dart map
  static Map<String, List<LeavingInvoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<LeavingInvoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = LeavingInvoice.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'due_on',
    'subtotal',
    'tax',
    'total',
    'problem',
  };
}
