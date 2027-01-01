//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SchoolShare {
  /// Returns a new [SchoolShare] instance.
  SchoolShare({
    required this.tenantId,
    required this.name,
    required this.since,
    required this.students,
    required this.enrolled,
    required this.share,
    required this.alone,
  });

  String tenantId;

  LocalizedText name;

  DateTime since;

  double students;

  double? enrolled;

  double share;

  double alone;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SchoolShare &&
          other.tenantId == tenantId &&
          other.name == name &&
          other.since == since &&
          other.students == students &&
          other.enrolled == enrolled &&
          other.share == share &&
          other.alone == alone;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (tenantId.hashCode) +
      (name.hashCode) +
      (since.hashCode) +
      (students.hashCode) +
      (enrolled == null ? 0 : enrolled!.hashCode) +
      (share.hashCode) +
      (alone.hashCode);

  @override
  String toString() =>
      'SchoolShare[tenantId=$tenantId, name=$name, since=$since, students=$students, enrolled=$enrolled, share=$share, alone=$alone]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'tenant_id'] = this.tenantId;
    json[r'name'] = this.name;
    json[r'since'] = _dateFormatter.format(this.since);
    json[r'students'] = this.students;
    if (this.enrolled != null) {
      json[r'enrolled'] = this.enrolled;
    } else {
      json[r'enrolled'] = null;
    }
    json[r'share'] = this.share;
    json[r'alone'] = this.alone;
    return json;
  }

  /// Returns a new [SchoolShare] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SchoolShare? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'tenant_id'),
            'Required key "SchoolShare[tenant_id]" is missing from JSON.');
        assert(json[r'tenant_id'] != null,
            'Required key "SchoolShare[tenant_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "SchoolShare[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "SchoolShare[name]" has a null value in JSON.');
        assert(json.containsKey(r'since'),
            'Required key "SchoolShare[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "SchoolShare[since]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "SchoolShare[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "SchoolShare[students]" has a null value in JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "SchoolShare[enrolled]" is missing from JSON.');
        assert(json.containsKey(r'share'),
            'Required key "SchoolShare[share]" is missing from JSON.');
        assert(json[r'share'] != null,
            'Required key "SchoolShare[share]" has a null value in JSON.');
        assert(json.containsKey(r'alone'),
            'Required key "SchoolShare[alone]" is missing from JSON.');
        assert(json[r'alone'] != null,
            'Required key "SchoolShare[alone]" has a null value in JSON.');
        return true;
      }());

      return SchoolShare(
        tenantId: mapValueOfType<String>(json, r'tenant_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        since: mapDateTime(json, r'since', r'')!,
        students: mapValueOfType<double>(json, r'students')!,
        enrolled: mapValueOfType<double>(json, r'enrolled'),
        share: mapValueOfType<double>(json, r'share')!,
        alone: mapValueOfType<double>(json, r'alone')!,
      );
    }
    return null;
  }

  static List<SchoolShare> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SchoolShare>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SchoolShare.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SchoolShare> mapFromJson(dynamic json) {
    final map = <String, SchoolShare>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SchoolShare.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SchoolShare-objects as value to a dart map
  static Map<String, List<SchoolShare>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SchoolShare>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SchoolShare.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'tenant_id',
    'name',
    'since',
    'students',
    'enrolled',
    'share',
    'alone',
  };
}
