//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupStudents {
  /// Returns a new [GroupStudents] instance.
  GroupStudents({
    required this.sections,
    required this.capacity,
    required this.enrolled,
    required this.male,
    required this.female,
    required this.saudi,
    required this.other,
    required this.unplaced,
    required this.withdrawn,
    required this.transferred,
    required this.leftThisMonth,
  });

  int sections;

  int? capacity;

  int enrolled;

  int male;

  int female;

  int saudi;

  int other;

  int unplaced;

  int withdrawn;

  int transferred;

  int leftThisMonth;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupStudents &&
          other.sections == sections &&
          other.capacity == capacity &&
          other.enrolled == enrolled &&
          other.male == male &&
          other.female == female &&
          other.saudi == saudi &&
          other.other == other &&
          other.unplaced == unplaced &&
          other.withdrawn == withdrawn &&
          other.transferred == transferred &&
          other.leftThisMonth == leftThisMonth;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sections.hashCode) +
      (capacity == null ? 0 : capacity!.hashCode) +
      (enrolled.hashCode) +
      (male.hashCode) +
      (female.hashCode) +
      (saudi.hashCode) +
      (other.hashCode) +
      (unplaced.hashCode) +
      (withdrawn.hashCode) +
      (transferred.hashCode) +
      (leftThisMonth.hashCode);

  @override
  String toString() =>
      'GroupStudents[sections=$sections, capacity=$capacity, enrolled=$enrolled, male=$male, female=$female, saudi=$saudi, other=$other, unplaced=$unplaced, withdrawn=$withdrawn, transferred=$transferred, leftThisMonth=$leftThisMonth]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'sections'] = this.sections;
    if (this.capacity != null) {
      json[r'capacity'] = this.capacity;
    } else {
      json[r'capacity'] = null;
    }
    json[r'enrolled'] = this.enrolled;
    json[r'male'] = this.male;
    json[r'female'] = this.female;
    json[r'saudi'] = this.saudi;
    json[r'other'] = this.other;
    json[r'unplaced'] = this.unplaced;
    json[r'withdrawn'] = this.withdrawn;
    json[r'transferred'] = this.transferred;
    json[r'left_this_month'] = this.leftThisMonth;
    return json;
  }

  /// Returns a new [GroupStudents] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupStudents? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'sections'),
            'Required key "GroupStudents[sections]" is missing from JSON.');
        assert(json[r'sections'] != null,
            'Required key "GroupStudents[sections]" has a null value in JSON.');
        assert(json.containsKey(r'capacity'),
            'Required key "GroupStudents[capacity]" is missing from JSON.');
        assert(json.containsKey(r'enrolled'),
            'Required key "GroupStudents[enrolled]" is missing from JSON.');
        assert(json[r'enrolled'] != null,
            'Required key "GroupStudents[enrolled]" has a null value in JSON.');
        assert(json.containsKey(r'male'),
            'Required key "GroupStudents[male]" is missing from JSON.');
        assert(json[r'male'] != null,
            'Required key "GroupStudents[male]" has a null value in JSON.');
        assert(json.containsKey(r'female'),
            'Required key "GroupStudents[female]" is missing from JSON.');
        assert(json[r'female'] != null,
            'Required key "GroupStudents[female]" has a null value in JSON.');
        assert(json.containsKey(r'saudi'),
            'Required key "GroupStudents[saudi]" is missing from JSON.');
        assert(json[r'saudi'] != null,
            'Required key "GroupStudents[saudi]" has a null value in JSON.');
        assert(json.containsKey(r'other'),
            'Required key "GroupStudents[other]" is missing from JSON.');
        assert(json[r'other'] != null,
            'Required key "GroupStudents[other]" has a null value in JSON.');
        assert(json.containsKey(r'unplaced'),
            'Required key "GroupStudents[unplaced]" is missing from JSON.');
        assert(json[r'unplaced'] != null,
            'Required key "GroupStudents[unplaced]" has a null value in JSON.');
        assert(json.containsKey(r'withdrawn'),
            'Required key "GroupStudents[withdrawn]" is missing from JSON.');
        assert(json[r'withdrawn'] != null,
            'Required key "GroupStudents[withdrawn]" has a null value in JSON.');
        assert(json.containsKey(r'transferred'),
            'Required key "GroupStudents[transferred]" is missing from JSON.');
        assert(json[r'transferred'] != null,
            'Required key "GroupStudents[transferred]" has a null value in JSON.');
        assert(json.containsKey(r'left_this_month'),
            'Required key "GroupStudents[left_this_month]" is missing from JSON.');
        assert(json[r'left_this_month'] != null,
            'Required key "GroupStudents[left_this_month]" has a null value in JSON.');
        return true;
      }());

      return GroupStudents(
        sections: mapValueOfType<int>(json, r'sections')!,
        capacity: mapValueOfType<int>(json, r'capacity'),
        enrolled: mapValueOfType<int>(json, r'enrolled')!,
        male: mapValueOfType<int>(json, r'male')!,
        female: mapValueOfType<int>(json, r'female')!,
        saudi: mapValueOfType<int>(json, r'saudi')!,
        other: mapValueOfType<int>(json, r'other')!,
        unplaced: mapValueOfType<int>(json, r'unplaced')!,
        withdrawn: mapValueOfType<int>(json, r'withdrawn')!,
        transferred: mapValueOfType<int>(json, r'transferred')!,
        leftThisMonth: mapValueOfType<int>(json, r'left_this_month')!,
      );
    }
    return null;
  }

  static List<GroupStudents> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupStudents>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupStudents.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupStudents> mapFromJson(dynamic json) {
    final map = <String, GroupStudents>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupStudents.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupStudents-objects as value to a dart map
  static Map<String, List<GroupStudents>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupStudents>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupStudents.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'sections',
    'capacity',
    'enrolled',
    'male',
    'female',
    'saudi',
    'other',
    'unplaced',
    'withdrawn',
    'transferred',
    'left_this_month',
  };
}
