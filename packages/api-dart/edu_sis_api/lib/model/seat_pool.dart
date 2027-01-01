//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SeatPool {
  /// Returns a new [SeatPool] instance.
  SeatPool({
    required this.gradeId,
    required this.grade,
    required this.gradeOrder,
    required this.gender,
    required this.seats,
    required this.taken,
    required this.pending,
    required this.waiting,
    required this.needsMeeting,
    required this.campus,
    this.free,
  });

  String gradeId;

  LocalizedText grade;

  int gradeOrder;

  String gender;

  int seats;

  int taken;

  int pending;

  int waiting;

  bool needsMeeting;

  CampusRef? campus;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  int? free;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SeatPool &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.gradeOrder == gradeOrder &&
          other.gender == gender &&
          other.seats == seats &&
          other.taken == taken &&
          other.pending == pending &&
          other.waiting == waiting &&
          other.needsMeeting == needsMeeting &&
          other.campus == campus &&
          other.free == free;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (gradeId.hashCode) +
      (grade.hashCode) +
      (gradeOrder.hashCode) +
      (gender.hashCode) +
      (seats.hashCode) +
      (taken.hashCode) +
      (pending.hashCode) +
      (waiting.hashCode) +
      (needsMeeting.hashCode) +
      (campus == null ? 0 : campus!.hashCode) +
      (free == null ? 0 : free!.hashCode);

  @override
  String toString() =>
      'SeatPool[gradeId=$gradeId, grade=$grade, gradeOrder=$gradeOrder, gender=$gender, seats=$seats, taken=$taken, pending=$pending, waiting=$waiting, needsMeeting=$needsMeeting, campus=$campus, free=$free]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'grade_order'] = this.gradeOrder;
    json[r'gender'] = this.gender;
    json[r'seats'] = this.seats;
    json[r'taken'] = this.taken;
    json[r'pending'] = this.pending;
    json[r'waiting'] = this.waiting;
    json[r'needs_meeting'] = this.needsMeeting;
    if (this.campus != null) {
      json[r'campus'] = this.campus;
    } else {
      json[r'campus'] = null;
    }
    if (this.free != null) {
      json[r'free'] = this.free;
    } else {
      json[r'free'] = null;
    }
    return json;
  }

  /// Returns a new [SeatPool] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SeatPool? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'grade_id'),
            'Required key "SeatPool[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "SeatPool[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "SeatPool[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "SeatPool[grade]" has a null value in JSON.');
        assert(json.containsKey(r'grade_order'),
            'Required key "SeatPool[grade_order]" is missing from JSON.');
        assert(json[r'grade_order'] != null,
            'Required key "SeatPool[grade_order]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "SeatPool[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "SeatPool[gender]" has a null value in JSON.');
        assert(json.containsKey(r'seats'),
            'Required key "SeatPool[seats]" is missing from JSON.');
        assert(json[r'seats'] != null,
            'Required key "SeatPool[seats]" has a null value in JSON.');
        assert(json.containsKey(r'taken'),
            'Required key "SeatPool[taken]" is missing from JSON.');
        assert(json[r'taken'] != null,
            'Required key "SeatPool[taken]" has a null value in JSON.');
        assert(json.containsKey(r'pending'),
            'Required key "SeatPool[pending]" is missing from JSON.');
        assert(json[r'pending'] != null,
            'Required key "SeatPool[pending]" has a null value in JSON.');
        assert(json.containsKey(r'waiting'),
            'Required key "SeatPool[waiting]" is missing from JSON.');
        assert(json[r'waiting'] != null,
            'Required key "SeatPool[waiting]" has a null value in JSON.');
        assert(json.containsKey(r'needs_meeting'),
            'Required key "SeatPool[needs_meeting]" is missing from JSON.');
        assert(json[r'needs_meeting'] != null,
            'Required key "SeatPool[needs_meeting]" has a null value in JSON.');
        assert(json.containsKey(r'campus'),
            'Required key "SeatPool[campus]" is missing from JSON.');
        return true;
      }());

      return SeatPool(
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        gradeOrder: mapValueOfType<int>(json, r'grade_order')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        seats: mapValueOfType<int>(json, r'seats')!,
        taken: mapValueOfType<int>(json, r'taken')!,
        pending: mapValueOfType<int>(json, r'pending')!,
        waiting: mapValueOfType<int>(json, r'waiting')!,
        needsMeeting: mapValueOfType<bool>(json, r'needs_meeting')!,
        campus: CampusRef.fromJson(json[r'campus']),
        free: mapValueOfType<int>(json, r'free'),
      );
    }
    return null;
  }

  static List<SeatPool> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SeatPool>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SeatPool.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SeatPool> mapFromJson(dynamic json) {
    final map = <String, SeatPool>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SeatPool.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SeatPool-objects as value to a dart map
  static Map<String, List<SeatPool>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SeatPool>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SeatPool.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'grade_id',
    'grade',
    'grade_order',
    'gender',
    'seats',
    'taken',
    'pending',
    'waiting',
    'needs_meeting',
    'campus',
  };
}
