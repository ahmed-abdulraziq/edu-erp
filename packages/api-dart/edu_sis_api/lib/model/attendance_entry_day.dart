//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AttendanceEntryDay {
  /// Returns a new [AttendanceEntryDay] instance.
  AttendanceEntryDay({
    required this.date,
    required this.hijri,
    required this.status,
    required this.minutesLate,
  });

  DateTime date;

  LocalizedText hijri;

  String status;

  int? minutesLate;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AttendanceEntryDay &&
          other.date == date &&
          other.hijri == hijri &&
          other.status == status &&
          other.minutesLate == minutesLate;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (date.hashCode) +
      (hijri.hashCode) +
      (status.hashCode) +
      (minutesLate == null ? 0 : minutesLate!.hashCode);

  @override
  String toString() =>
      'AttendanceEntryDay[date=$date, hijri=$hijri, status=$status, minutesLate=$minutesLate]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'date'] = _dateFormatter.format(this.date);
    json[r'hijri'] = this.hijri;
    json[r'status'] = this.status;
    if (this.minutesLate != null) {
      json[r'minutes_late'] = this.minutesLate;
    } else {
      json[r'minutes_late'] = null;
    }
    return json;
  }

  /// Returns a new [AttendanceEntryDay] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AttendanceEntryDay? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'date'),
            'Required key "AttendanceEntryDay[date]" is missing from JSON.');
        assert(json[r'date'] != null,
            'Required key "AttendanceEntryDay[date]" has a null value in JSON.');
        assert(json.containsKey(r'hijri'),
            'Required key "AttendanceEntryDay[hijri]" is missing from JSON.');
        assert(json[r'hijri'] != null,
            'Required key "AttendanceEntryDay[hijri]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "AttendanceEntryDay[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "AttendanceEntryDay[status]" has a null value in JSON.');
        assert(json.containsKey(r'minutes_late'),
            'Required key "AttendanceEntryDay[minutes_late]" is missing from JSON.');
        return true;
      }());

      return AttendanceEntryDay(
        date: mapDateTime(json, r'date', r'')!,
        hijri: LocalizedText.fromJson(json[r'hijri'])!,
        status: mapValueOfType<String>(json, r'status')!,
        minutesLate: mapValueOfType<int>(json, r'minutes_late'),
      );
    }
    return null;
  }

  static List<AttendanceEntryDay> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AttendanceEntryDay>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AttendanceEntryDay.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AttendanceEntryDay> mapFromJson(dynamic json) {
    final map = <String, AttendanceEntryDay>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AttendanceEntryDay.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AttendanceEntryDay-objects as value to a dart map
  static Map<String, List<AttendanceEntryDay>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AttendanceEntryDay>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AttendanceEntryDay.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'date',
    'hijri',
    'status',
    'minutes_late',
  };
}
