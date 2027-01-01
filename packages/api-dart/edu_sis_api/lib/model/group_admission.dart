//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupAdmission {
  /// Returns a new [GroupAdmission] instance.
  GroupAdmission({
    required this.academicYear,
    required this.opensOn,
    required this.closesOn,
    required this.applications,
    required this.waitlisted,
    required this.accepted,
    required this.registered,
    required this.closed,
    required this.seats,
    required this.seatsLeft,
  });

  String? academicYear;

  DateTime opensOn;

  DateTime closesOn;

  int applications;

  int waitlisted;

  int accepted;

  int registered;

  int closed;

  int seats;

  int seatsLeft;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupAdmission &&
          other.academicYear == academicYear &&
          other.opensOn == opensOn &&
          other.closesOn == closesOn &&
          other.applications == applications &&
          other.waitlisted == waitlisted &&
          other.accepted == accepted &&
          other.registered == registered &&
          other.closed == closed &&
          other.seats == seats &&
          other.seatsLeft == seatsLeft;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (academicYear == null ? 0 : academicYear!.hashCode) +
      (opensOn.hashCode) +
      (closesOn.hashCode) +
      (applications.hashCode) +
      (waitlisted.hashCode) +
      (accepted.hashCode) +
      (registered.hashCode) +
      (closed.hashCode) +
      (seats.hashCode) +
      (seatsLeft.hashCode);

  @override
  String toString() =>
      'GroupAdmission[academicYear=$academicYear, opensOn=$opensOn, closesOn=$closesOn, applications=$applications, waitlisted=$waitlisted, accepted=$accepted, registered=$registered, closed=$closed, seats=$seats, seatsLeft=$seatsLeft]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.academicYear != null) {
      json[r'academic_year'] = this.academicYear;
    } else {
      json[r'academic_year'] = null;
    }
    json[r'opens_on'] = _dateFormatter.format(this.opensOn);
    json[r'closes_on'] = _dateFormatter.format(this.closesOn);
    json[r'applications'] = this.applications;
    json[r'waitlisted'] = this.waitlisted;
    json[r'accepted'] = this.accepted;
    json[r'registered'] = this.registered;
    json[r'closed'] = this.closed;
    json[r'seats'] = this.seats;
    json[r'seats_left'] = this.seatsLeft;
    return json;
  }

  /// Returns a new [GroupAdmission] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupAdmission? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'academic_year'),
            'Required key "GroupAdmission[academic_year]" is missing from JSON.');
        assert(json.containsKey(r'opens_on'),
            'Required key "GroupAdmission[opens_on]" is missing from JSON.');
        assert(json[r'opens_on'] != null,
            'Required key "GroupAdmission[opens_on]" has a null value in JSON.');
        assert(json.containsKey(r'closes_on'),
            'Required key "GroupAdmission[closes_on]" is missing from JSON.');
        assert(json[r'closes_on'] != null,
            'Required key "GroupAdmission[closes_on]" has a null value in JSON.');
        assert(json.containsKey(r'applications'),
            'Required key "GroupAdmission[applications]" is missing from JSON.');
        assert(json[r'applications'] != null,
            'Required key "GroupAdmission[applications]" has a null value in JSON.');
        assert(json.containsKey(r'waitlisted'),
            'Required key "GroupAdmission[waitlisted]" is missing from JSON.');
        assert(json[r'waitlisted'] != null,
            'Required key "GroupAdmission[waitlisted]" has a null value in JSON.');
        assert(json.containsKey(r'accepted'),
            'Required key "GroupAdmission[accepted]" is missing from JSON.');
        assert(json[r'accepted'] != null,
            'Required key "GroupAdmission[accepted]" has a null value in JSON.');
        assert(json.containsKey(r'registered'),
            'Required key "GroupAdmission[registered]" is missing from JSON.');
        assert(json[r'registered'] != null,
            'Required key "GroupAdmission[registered]" has a null value in JSON.');
        assert(json.containsKey(r'closed'),
            'Required key "GroupAdmission[closed]" is missing from JSON.');
        assert(json[r'closed'] != null,
            'Required key "GroupAdmission[closed]" has a null value in JSON.');
        assert(json.containsKey(r'seats'),
            'Required key "GroupAdmission[seats]" is missing from JSON.');
        assert(json[r'seats'] != null,
            'Required key "GroupAdmission[seats]" has a null value in JSON.');
        assert(json.containsKey(r'seats_left'),
            'Required key "GroupAdmission[seats_left]" is missing from JSON.');
        assert(json[r'seats_left'] != null,
            'Required key "GroupAdmission[seats_left]" has a null value in JSON.');
        return true;
      }());

      return GroupAdmission(
        academicYear: mapValueOfType<String>(json, r'academic_year'),
        opensOn: mapDateTime(json, r'opens_on', r'')!,
        closesOn: mapDateTime(json, r'closes_on', r'')!,
        applications: mapValueOfType<int>(json, r'applications')!,
        waitlisted: mapValueOfType<int>(json, r'waitlisted')!,
        accepted: mapValueOfType<int>(json, r'accepted')!,
        registered: mapValueOfType<int>(json, r'registered')!,
        closed: mapValueOfType<int>(json, r'closed')!,
        seats: mapValueOfType<int>(json, r'seats')!,
        seatsLeft: mapValueOfType<int>(json, r'seats_left')!,
      );
    }
    return null;
  }

  static List<GroupAdmission> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupAdmission>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupAdmission.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupAdmission> mapFromJson(dynamic json) {
    final map = <String, GroupAdmission>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupAdmission.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupAdmission-objects as value to a dart map
  static Map<String, List<GroupAdmission>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupAdmission>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupAdmission.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'academic_year',
    'opens_on',
    'closes_on',
    'applications',
    'waitlisted',
    'accepted',
    'registered',
    'closed',
    'seats',
    'seats_left',
  };
}
