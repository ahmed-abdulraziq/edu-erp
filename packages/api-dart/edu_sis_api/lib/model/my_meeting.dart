//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyMeeting {
  /// Returns a new [MyMeeting] instance.
  MyMeeting({
    required this.kind,
    required this.startsAt,
    required this.place,
  });

  String kind;

  DateTime startsAt;

  String place;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyMeeting &&
          other.kind == kind &&
          other.startsAt == startsAt &&
          other.place == place;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (kind.hashCode) + (startsAt.hashCode) + (place.hashCode);

  @override
  String toString() =>
      'MyMeeting[kind=$kind, startsAt=$startsAt, place=$place]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'kind'] = this.kind;
    json[r'starts_at'] = this.startsAt.toUtc().toIso8601String();
    json[r'place'] = this.place;
    return json;
  }

  /// Returns a new [MyMeeting] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyMeeting? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'kind'),
            'Required key "MyMeeting[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "MyMeeting[kind]" has a null value in JSON.');
        assert(json.containsKey(r'starts_at'),
            'Required key "MyMeeting[starts_at]" is missing from JSON.');
        assert(json[r'starts_at'] != null,
            'Required key "MyMeeting[starts_at]" has a null value in JSON.');
        assert(json.containsKey(r'place'),
            'Required key "MyMeeting[place]" is missing from JSON.');
        assert(json[r'place'] != null,
            'Required key "MyMeeting[place]" has a null value in JSON.');
        return true;
      }());

      return MyMeeting(
        kind: mapValueOfType<String>(json, r'kind')!,
        startsAt: mapDateTime(json, r'starts_at', r'')!,
        place: mapValueOfType<String>(json, r'place')!,
      );
    }
    return null;
  }

  static List<MyMeeting> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyMeeting>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyMeeting.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyMeeting> mapFromJson(dynamic json) {
    final map = <String, MyMeeting>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyMeeting.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyMeeting-objects as value to a dart map
  static Map<String, List<MyMeeting>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyMeeting>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyMeeting.listFromJson(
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
    'starts_at',
    'place',
  };
}
