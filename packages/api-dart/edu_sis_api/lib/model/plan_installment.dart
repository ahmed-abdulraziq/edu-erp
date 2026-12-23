//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PlanInstallment {
  /// Returns a new [PlanInstallment] instance.
  PlanInstallment({
    required this.seq,
    required this.dueOn,
    required this.percent,
    required this.issued,
  });

  int seq;

  DateTime dueOn;

  double percent;

  bool issued;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PlanInstallment &&
          other.seq == seq &&
          other.dueOn == dueOn &&
          other.percent == percent &&
          other.issued == issued;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seq.hashCode) +
      (dueOn.hashCode) +
      (percent.hashCode) +
      (issued.hashCode);

  @override
  String toString() =>
      'PlanInstallment[seq=$seq, dueOn=$dueOn, percent=$percent, issued=$issued]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'seq'] = this.seq;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'percent'] = this.percent;
    json[r'issued'] = this.issued;
    return json;
  }

  /// Returns a new [PlanInstallment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PlanInstallment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seq'),
            'Required key "PlanInstallment[seq]" is missing from JSON.');
        assert(json[r'seq'] != null,
            'Required key "PlanInstallment[seq]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "PlanInstallment[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "PlanInstallment[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'percent'),
            'Required key "PlanInstallment[percent]" is missing from JSON.');
        assert(json[r'percent'] != null,
            'Required key "PlanInstallment[percent]" has a null value in JSON.');
        assert(json.containsKey(r'issued'),
            'Required key "PlanInstallment[issued]" is missing from JSON.');
        assert(json[r'issued'] != null,
            'Required key "PlanInstallment[issued]" has a null value in JSON.');
        return true;
      }());

      return PlanInstallment(
        seq: mapValueOfType<int>(json, r'seq')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        percent: mapValueOfType<double>(json, r'percent')!,
        issued: mapValueOfType<bool>(json, r'issued')!,
      );
    }
    return null;
  }

  static List<PlanInstallment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PlanInstallment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PlanInstallment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PlanInstallment> mapFromJson(dynamic json) {
    final map = <String, PlanInstallment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PlanInstallment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PlanInstallment-objects as value to a dart map
  static Map<String, List<PlanInstallment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PlanInstallment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PlanInstallment.listFromJson(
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
    'percent',
    'issued',
  };
}
