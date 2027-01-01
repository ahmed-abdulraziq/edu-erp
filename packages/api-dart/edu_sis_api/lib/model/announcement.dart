//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class Announcement {
  /// Returns a new [Announcement] instance.
  Announcement({
    required this.id,
    required this.title,
    required this.text,
    required this.startsOn,
    required this.endsOn,
  });

  String id;

  LocalizedText title;

  LocalizedText text;

  DateTime startsOn;

  DateTime endsOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Announcement &&
          other.id == id &&
          other.title == title &&
          other.text == text &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (title.hashCode) +
      (text.hashCode) +
      (startsOn.hashCode) +
      (endsOn.hashCode);

  @override
  String toString() =>
      'Announcement[id=$id, title=$title, text=$text, startsOn=$startsOn, endsOn=$endsOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'title'] = this.title;
    json[r'text'] = this.text;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    return json;
  }

  /// Returns a new [Announcement] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static Announcement? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "Announcement[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "Announcement[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'),
            'Required key "Announcement[title]" is missing from JSON.');
        assert(json[r'title'] != null,
            'Required key "Announcement[title]" has a null value in JSON.');
        assert(json.containsKey(r'text'),
            'Required key "Announcement[text]" is missing from JSON.');
        assert(json[r'text'] != null,
            'Required key "Announcement[text]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "Announcement[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "Announcement[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "Announcement[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "Announcement[ends_on]" has a null value in JSON.');
        return true;
      }());

      return Announcement(
        id: mapValueOfType<String>(json, r'id')!,
        title: LocalizedText.fromJson(json[r'title'])!,
        text: LocalizedText.fromJson(json[r'text'])!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
      );
    }
    return null;
  }

  static List<Announcement> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <Announcement>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = Announcement.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, Announcement> mapFromJson(dynamic json) {
    final map = <String, Announcement>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = Announcement.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of Announcement-objects as value to a dart map
  static Map<String, List<Announcement>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<Announcement>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = Announcement.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'title',
    'text',
    'starts_on',
    'ends_on',
  };
}
