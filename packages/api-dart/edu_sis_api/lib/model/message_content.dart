//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessageContent {
  /// Returns a new [MessageContent] instance.
  MessageContent({
    required this.title,
    required this.titleEn,
    required this.text,
    required this.textEn,
    required this.audience,
    this.audienceIds = const [],
    required this.bothGuardians,
  });

  String? title;

  String? titleEn;

  String? text;

  String? textEn;

  String? audience;

  List<String>? audienceIds;

  bool bothGuardians;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageContent &&
          other.title == title &&
          other.titleEn == titleEn &&
          other.text == text &&
          other.textEn == textEn &&
          other.audience == audience &&
          _deepEquality.equals(other.audienceIds, audienceIds) &&
          other.bothGuardians == bothGuardians;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (title == null ? 0 : title!.hashCode) +
      (titleEn == null ? 0 : titleEn!.hashCode) +
      (text == null ? 0 : text!.hashCode) +
      (textEn == null ? 0 : textEn!.hashCode) +
      (audience == null ? 0 : audience!.hashCode) +
      (audienceIds == null ? 0 : audienceIds!.hashCode) +
      (bothGuardians.hashCode);

  @override
  String toString() =>
      'MessageContent[title=$title, titleEn=$titleEn, text=$text, textEn=$textEn, audience=$audience, audienceIds=$audienceIds, bothGuardians=$bothGuardians]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.title != null) {
      json[r'title'] = this.title;
    } else {
      json[r'title'] = null;
    }
    if (this.titleEn != null) {
      json[r'title_en'] = this.titleEn;
    } else {
      json[r'title_en'] = null;
    }
    if (this.text != null) {
      json[r'text'] = this.text;
    } else {
      json[r'text'] = null;
    }
    if (this.textEn != null) {
      json[r'text_en'] = this.textEn;
    } else {
      json[r'text_en'] = null;
    }
    if (this.audience != null) {
      json[r'audience'] = this.audience;
    } else {
      json[r'audience'] = null;
    }
    if (this.audienceIds != null) {
      json[r'audience_ids'] = this.audienceIds;
    } else {
      json[r'audience_ids'] = null;
    }
    json[r'both_guardians'] = this.bothGuardians;
    return json;
  }

  /// Returns a new [MessageContent] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MessageContent? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'title'),
            'Required key "MessageContent[title]" is missing from JSON.');
        assert(json.containsKey(r'title_en'),
            'Required key "MessageContent[title_en]" is missing from JSON.');
        assert(json.containsKey(r'text'),
            'Required key "MessageContent[text]" is missing from JSON.');
        assert(json.containsKey(r'text_en'),
            'Required key "MessageContent[text_en]" is missing from JSON.');
        assert(json.containsKey(r'audience'),
            'Required key "MessageContent[audience]" is missing from JSON.');
        assert(json.containsKey(r'audience_ids'),
            'Required key "MessageContent[audience_ids]" is missing from JSON.');
        assert(json.containsKey(r'both_guardians'),
            'Required key "MessageContent[both_guardians]" is missing from JSON.');
        assert(json[r'both_guardians'] != null,
            'Required key "MessageContent[both_guardians]" has a null value in JSON.');
        return true;
      }());

      return MessageContent(
        title: mapValueOfType<String>(json, r'title'),
        titleEn: mapValueOfType<String>(json, r'title_en'),
        text: mapValueOfType<String>(json, r'text'),
        textEn: mapValueOfType<String>(json, r'text_en'),
        audience: mapValueOfType<String>(json, r'audience'),
        audienceIds: json[r'audience_ids'] is Iterable
            ? (json[r'audience_ids'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        bothGuardians: mapValueOfType<bool>(json, r'both_guardians')!,
      );
    }
    return null;
  }

  static List<MessageContent> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MessageContent>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MessageContent.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MessageContent> mapFromJson(dynamic json) {
    final map = <String, MessageContent>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MessageContent.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MessageContent-objects as value to a dart map
  static Map<String, List<MessageContent>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MessageContent>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MessageContent.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'title',
    'title_en',
    'text',
    'text_en',
    'audience',
    'audience_ids',
    'both_guardians',
  };
}
