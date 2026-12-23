//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InstallmentCollection {
  /// Returns a new [InstallmentCollection] instance.
  InstallmentCollection({
    required this.seq,
    required this.dueOn,
    required this.billed,
    required this.collected,
  });

  int seq;

  DateTime dueOn;

  double billed;

  double collected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InstallmentCollection &&
          other.seq == seq &&
          other.dueOn == dueOn &&
          other.billed == billed &&
          other.collected == collected;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seq.hashCode) +
      (dueOn.hashCode) +
      (billed.hashCode) +
      (collected.hashCode);

  @override
  String toString() =>
      'InstallmentCollection[seq=$seq, dueOn=$dueOn, billed=$billed, collected=$collected]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'seq'] = this.seq;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'billed'] = this.billed;
    json[r'collected'] = this.collected;
    return json;
  }

  /// Returns a new [InstallmentCollection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InstallmentCollection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seq'),
            'Required key "InstallmentCollection[seq]" is missing from JSON.');
        assert(json[r'seq'] != null,
            'Required key "InstallmentCollection[seq]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "InstallmentCollection[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "InstallmentCollection[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'billed'),
            'Required key "InstallmentCollection[billed]" is missing from JSON.');
        assert(json[r'billed'] != null,
            'Required key "InstallmentCollection[billed]" has a null value in JSON.');
        assert(json.containsKey(r'collected'),
            'Required key "InstallmentCollection[collected]" is missing from JSON.');
        assert(json[r'collected'] != null,
            'Required key "InstallmentCollection[collected]" has a null value in JSON.');
        return true;
      }());

      return InstallmentCollection(
        seq: mapValueOfType<int>(json, r'seq')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        billed: mapValueOfType<double>(json, r'billed')!,
        collected: mapValueOfType<double>(json, r'collected')!,
      );
    }
    return null;
  }

  static List<InstallmentCollection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InstallmentCollection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InstallmentCollection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InstallmentCollection> mapFromJson(dynamic json) {
    final map = <String, InstallmentCollection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InstallmentCollection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InstallmentCollection-objects as value to a dart map
  static Map<String, List<InstallmentCollection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InstallmentCollection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InstallmentCollection.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'seq',
    'due_on',
    'billed',
    'collected',
  };
}
