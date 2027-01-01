//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Difference {
  /// Returns a new [Difference] instance.
  Difference({
    required this.kind,
    required this.subject,
    required this.expected,
    required this.actual,
    required this.detail,
    this.guardianId,
    this.guardian,
  });

  String kind;

  String subject;

  double? expected;

  double? actual;

  String? detail;

  String? guardianId;

  LocalizedText? guardian;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Difference &&
          other.kind == kind &&
          other.subject == subject &&
          other.expected == expected &&
          other.actual == actual &&
          other.detail == detail &&
          other.guardianId == guardianId &&
          other.guardian == guardian;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) +
      (subject.hashCode) +
      (expected == null ? 0 : expected!.hashCode) +
      (actual == null ? 0 : actual!.hashCode) +
      (detail == null ? 0 : detail!.hashCode) +
      (guardianId == null ? 0 : guardianId!.hashCode) +
      (guardian == null ? 0 : guardian!.hashCode);

  @override
  String toString() =>
      'Difference[kind=$kind, subject=$subject, expected=$expected, actual=$actual, detail=$detail, guardianId=$guardianId, guardian=$guardian]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'subject'] = this.subject;
    if (this.expected != null) {
      json[r'expected'] = this.expected;
    } else {
      json[r'expected'] = null;
    }
    if (this.actual != null) {
      json[r'actual'] = this.actual;
    } else {
      json[r'actual'] = null;
    }
    if (this.detail != null) {
      json[r'detail'] = this.detail;
    } else {
      json[r'detail'] = null;
    }
    if (this.guardianId != null) {
      json[r'guardian_id'] = this.guardianId;
    } else {
      json[r'guardian_id'] = null;
    }
    if (this.guardian != null) {
      json[r'guardian'] = this.guardian;
    } else {
      json[r'guardian'] = null;
    }
    return json;
  }

  /// Returns a new [Difference] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Difference? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "Difference[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "Difference[kind]" has a null value in JSON.');
        assert(json.containsKey(r'subject'),
            'Required key "Difference[subject]" is missing from JSON.');
        assert(json[r'subject'] != null,
            'Required key "Difference[subject]" has a null value in JSON.');
        assert(json.containsKey(r'expected'),
            'Required key "Difference[expected]" is missing from JSON.');
        assert(json.containsKey(r'actual'),
            'Required key "Difference[actual]" is missing from JSON.');
        assert(json.containsKey(r'detail'),
            'Required key "Difference[detail]" is missing from JSON.');
        return true;
      }());

      return Difference(
        kind: mapValueOfType<String>(json, r'kind')!,
        subject: mapValueOfType<String>(json, r'subject')!,
        expected: mapValueOfType<double>(json, r'expected'),
        actual: mapValueOfType<double>(json, r'actual'),
        detail: mapValueOfType<String>(json, r'detail'),
        guardianId: mapValueOfType<String>(json, r'guardian_id'),
        guardian: LocalizedText.fromJson(json[r'guardian']),
      );
    }
    return null;
  }

  static List<Difference> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Difference>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Difference.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Difference> mapFromJson(dynamic json) {
    final map = <String, Difference>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Difference.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Difference-objects as value to a dart map
  static Map<String, List<Difference>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Difference>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Difference.listFromJson(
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
    'subject',
    'expected',
    'actual',
    'detail',
  };
}
