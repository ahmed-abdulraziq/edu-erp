//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlannedInvoice {
  /// Returns a new [PlannedInvoice] instance.
  PlannedInvoice({
    required this.kind,
    required this.dueOn,
    required this.net,
    required this.tax,
    required this.total,
  });

  String kind;

  DateTime dueOn;

  double net;

  double tax;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlannedInvoice &&
          other.kind == kind &&
          other.dueOn == dueOn &&
          other.net == net &&
          other.tax == tax &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (dueOn.hashCode) +
      (net.hashCode) +
      (tax.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'PlannedInvoice[kind=$kind, dueOn=$dueOn, net=$net, tax=$tax, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'net'] = this.net;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [PlannedInvoice] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlannedInvoice? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "PlannedInvoice[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "PlannedInvoice[kind]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "PlannedInvoice[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "PlannedInvoice[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'net'),
            'Required key "PlannedInvoice[net]" is missing from JSON.');
        assert(json[r'net'] != null,
            'Required key "PlannedInvoice[net]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "PlannedInvoice[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "PlannedInvoice[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "PlannedInvoice[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "PlannedInvoice[total]" has a null value in JSON.');
        return true;
      }());

      return PlannedInvoice(
        kind: mapValueOfType<String>(json, r'kind')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        net: mapValueOfType<double>(json, r'net')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<PlannedInvoice> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlannedInvoice>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlannedInvoice.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlannedInvoice> mapFromJson(dynamic json) {
    final map = <String, PlannedInvoice>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlannedInvoice.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlannedInvoice-objects as value to a dart map
  static Map<String, List<PlannedInvoice>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlannedInvoice>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlannedInvoice.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'kind',
    'due_on',
    'net',
    'tax',
    'total',
  };
}
