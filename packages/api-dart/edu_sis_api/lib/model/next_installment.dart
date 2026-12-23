//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class NextInstallment {
  /// Returns a new [NextInstallment] instance.
  NextInstallment({
    required this.seq,
    required this.percent,
    required this.dueOn,
    required this.issuesOn,
  });

  int seq;

  double percent;

  DateTime dueOn;

  DateTime issuesOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is NextInstallment &&
          other.seq == seq &&
          other.percent == percent &&
          other.dueOn == dueOn &&
          other.issuesOn == issuesOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seq.hashCode) +
      (percent.hashCode) +
      (dueOn.hashCode) +
      (issuesOn.hashCode);

  @override
  String toString() =>
      'NextInstallment[seq=$seq, percent=$percent, dueOn=$dueOn, issuesOn=$issuesOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'seq'] = this.seq;
    json[r'percent'] = this.percent;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'issues_on'] = _dateFormatter.format(this.issuesOn);
    return json;
  }

  /// Returns a new [NextInstallment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static NextInstallment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seq'),
            'Required key "NextInstallment[seq]" is missing from JSON.');
        assert(json[r'seq'] != null,
            'Required key "NextInstallment[seq]" has a null value in JSON.');
        assert(json.containsKey(r'percent'),
            'Required key "NextInstallment[percent]" is missing from JSON.');
        assert(json[r'percent'] != null,
            'Required key "NextInstallment[percent]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "NextInstallment[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "NextInstallment[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'issues_on'),
            'Required key "NextInstallment[issues_on]" is missing from JSON.');
        assert(json[r'issues_on'] != null,
            'Required key "NextInstallment[issues_on]" has a null value in JSON.');
        return true;
      }());

      return NextInstallment(
        seq: mapValueOfType<int>(json, r'seq')!,
        percent: mapValueOfType<double>(json, r'percent')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        issuesOn: mapDateTime(json, r'issues_on', r'')!,
      );
    }
    return null;
  }

  static List<NextInstallment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <NextInstallment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = NextInstallment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, NextInstallment> mapFromJson(dynamic json) {
    final map = <String, NextInstallment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = NextInstallment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of NextInstallment-objects as value to a dart map
  static Map<String, List<NextInstallment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<NextInstallment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = NextInstallment.listFromJson(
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
    'issues_on',
  };
}
