//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AnnouncementRow {
  /// Returns a new [AnnouncementRow] instance.
  AnnouncementRow({
    required this.id,
    required this.title,
    required this.titleEn,
    required this.text,
    required this.textEn,
    required this.audience,
    this.audienceIds = const [],
    required this.forGuardians,
    required this.forStudents,
    required this.startsOn,
    required this.endsOn,
    required this.state,
  });

  String id;

  String title;

  String? titleEn;

  String text;

  String? textEn;

  AudienceLabel audience;

  List<String> audienceIds;

  bool forGuardians;

  bool forStudents;

  DateTime startsOn;

  DateTime endsOn;

  String state;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AnnouncementRow &&
          other.id == id &&
          other.title == title &&
          other.titleEn == titleEn &&
          other.text == text &&
          other.textEn == textEn &&
          other.audience == audience &&
          _deepEquality.equals(other.audienceIds, audienceIds) &&
          other.forGuardians == forGuardians &&
          other.forStudents == forStudents &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn &&
          other.state == state;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (title.hashCode) +
      (titleEn == null ? 0 : titleEn!.hashCode) +
      (text.hashCode) +
      (textEn == null ? 0 : textEn!.hashCode) +
      (audience.hashCode) +
      (audienceIds.hashCode) +
      (forGuardians.hashCode) +
      (forStudents.hashCode) +
      (startsOn.hashCode) +
      (endsOn.hashCode) +
      (state.hashCode);

  @override
  String toString() =>
      'AnnouncementRow[id=$id, title=$title, titleEn=$titleEn, text=$text, textEn=$textEn, audience=$audience, audienceIds=$audienceIds, forGuardians=$forGuardians, forStudents=$forStudents, startsOn=$startsOn, endsOn=$endsOn, state=$state]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'title'] = this.title;
    if (this.titleEn != null) {
      json[r'title_en'] = this.titleEn;
    } else {
      json[r'title_en'] = null;
    }
    json[r'text'] = this.text;
    if (this.textEn != null) {
      json[r'text_en'] = this.textEn;
    } else {
      json[r'text_en'] = null;
    }
    json[r'audience'] = this.audience;
    json[r'audience_ids'] = this.audienceIds;
    json[r'for_guardians'] = this.forGuardians;
    json[r'for_students'] = this.forStudents;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    json[r'state'] = this.state;
    return json;
  }

  /// Returns a new [AnnouncementRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AnnouncementRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "AnnouncementRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "AnnouncementRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'),
            'Required key "AnnouncementRow[title]" is missing from JSON.');
        assert(json[r'title'] != null,
            'Required key "AnnouncementRow[title]" has a null value in JSON.');
        assert(json.containsKey(r'title_en'),
            'Required key "AnnouncementRow[title_en]" is missing from JSON.');
        assert(json.containsKey(r'text'),
            'Required key "AnnouncementRow[text]" is missing from JSON.');
        assert(json[r'text'] != null,
            'Required key "AnnouncementRow[text]" has a null value in JSON.');
        assert(json.containsKey(r'text_en'),
            'Required key "AnnouncementRow[text_en]" is missing from JSON.');
        assert(json.containsKey(r'audience'),
            'Required key "AnnouncementRow[audience]" is missing from JSON.');
        assert(json[r'audience'] != null,
            'Required key "AnnouncementRow[audience]" has a null value in JSON.');
        assert(json.containsKey(r'audience_ids'),
            'Required key "AnnouncementRow[audience_ids]" is missing from JSON.');
        assert(json[r'audience_ids'] != null,
            'Required key "AnnouncementRow[audience_ids]" has a null value in JSON.');
        assert(json.containsKey(r'for_guardians'),
            'Required key "AnnouncementRow[for_guardians]" is missing from JSON.');
        assert(json[r'for_guardians'] != null,
            'Required key "AnnouncementRow[for_guardians]" has a null value in JSON.');
        assert(json.containsKey(r'for_students'),
            'Required key "AnnouncementRow[for_students]" is missing from JSON.');
        assert(json[r'for_students'] != null,
            'Required key "AnnouncementRow[for_students]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "AnnouncementRow[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "AnnouncementRow[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "AnnouncementRow[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "AnnouncementRow[ends_on]" has a null value in JSON.');
        assert(json.containsKey(r'state'),
            'Required key "AnnouncementRow[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "AnnouncementRow[state]" has a null value in JSON.');
        return true;
      }());

      return AnnouncementRow(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        titleEn: mapValueOfType<String>(json, r'title_en'),
        text: mapValueOfType<String>(json, r'text')!,
        textEn: mapValueOfType<String>(json, r'text_en'),
        audience: AudienceLabel.fromJson(json[r'audience'])!,
        audienceIds: json[r'audience_ids'] is Iterable
            ? (json[r'audience_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        forGuardians: mapValueOfType<bool>(json, r'for_guardians')!,
        forStudents: mapValueOfType<bool>(json, r'for_students')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
        state: mapValueOfType<String>(json, r'state')!,
      );
    }
    return null;
  }

  static List<AnnouncementRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AnnouncementRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AnnouncementRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AnnouncementRow> mapFromJson(dynamic json) {
    final map = <String, AnnouncementRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AnnouncementRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AnnouncementRow-objects as value to a dart map
  static Map<String, List<AnnouncementRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AnnouncementRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AnnouncementRow.listFromJson(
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
    'title_en',
    'text',
    'text_en',
    'audience',
    'audience_ids',
    'for_guardians',
    'for_students',
    'starts_on',
    'ends_on',
    'state',
  };
}
