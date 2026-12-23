//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CanceledInstallment {
  /// Returns a new [CanceledInstallment] instance.
  CanceledInstallment({
    required this.seq,
    required this.percent,
    required this.dueOn,
  });

  int seq;

  double percent;

  DateTime dueOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CanceledInstallment &&
          other.seq == seq &&
          other.percent == percent &&
          other.dueOn == dueOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seq.hashCode) + (percent.hashCode) + (dueOn.hashCode);

  @override
  String toString() =>
      'CanceledInstallment[seq=$seq, percent=$percent, dueOn=$dueOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'seq'] = this.seq;
    json[r'percent'] = this.percent;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    return json;
  }

  /// Returns a new [CanceledInstallment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CanceledInstallment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seq'),
            'Required key "CanceledInstallment[seq]" is missing from JSON.');
        assert(json[r'seq'] != null,
            'Required key "CanceledInstallment[seq]" has a null value in JSON.');
        assert(json.containsKey(r'percent'),
            'Required key "CanceledInstallment[percent]" is missing from JSON.');
        assert(json[r'percent'] != null,
            'Required key "CanceledInstallment[percent]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "CanceledInstallment[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "CanceledInstallment[due_on]" has a null value in JSON.');
        return true;
      }());

      return CanceledInstallment(
        seq: mapValueOfType<int>(json, r'seq')!,
        percent: mapValueOfType<double>(json, r'percent')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
      );
    }
    return null;
  }

  static List<CanceledInstallment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CanceledInstallment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CanceledInstallment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CanceledInstallment> mapFromJson(dynamic json) {
    final map = <String, CanceledInstallment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CanceledInstallment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CanceledInstallment-objects as value to a dart map
  static Map<String, List<CanceledInstallment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CanceledInstallment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CanceledInstallment.listFromJson(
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
    'percent',
    'due_on',
  };
}
