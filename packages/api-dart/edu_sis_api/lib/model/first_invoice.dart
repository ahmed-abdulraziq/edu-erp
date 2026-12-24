//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FirstInvoice {
  /// Returns a new [FirstInvoice] instance.
  FirstInvoice({
    required this.id,
    required this.number,
    required this.dueOn,
    required this.total,
  });

  String id;

  String number;

  DateTime dueOn;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FirstInvoice &&
          other.id == id &&
          other.number == number &&
          other.dueOn == dueOn &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (number.hashCode) + (dueOn.hashCode) + (total.hashCode);

  @override
  String toString() =>
      'FirstInvoice[id=$id, number=$number, dueOn=$dueOn, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [FirstInvoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FirstInvoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "FirstInvoice[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "FirstInvoice[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "FirstInvoice[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "FirstInvoice[number]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "FirstInvoice[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "FirstInvoice[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "FirstInvoice[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "FirstInvoice[total]" has a null value in JSON.');
        return true;
      }());

      return FirstInvoice(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<FirstInvoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FirstInvoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FirstInvoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FirstInvoice> mapFromJson(dynamic json) {
    final map = <String, FirstInvoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FirstInvoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FirstInvoice-objects as value to a dart map
  static Map<String, List<FirstInvoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FirstInvoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FirstInvoice.listFromJson(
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
    'due_on',
    'total',
  };
}
