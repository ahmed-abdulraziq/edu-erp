//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessageRow {
  /// Returns a new [MessageRow] instance.
  MessageRow({
    required this.id,
    required this.title,
    required this.audience,
    required this.sms,
    required this.createdAt,
    required this.finishedAt,
    required this.recipients,
    required this.reached,
  });

  String id;

  String title;

  AudienceLabel audience;

  String sms;

  DateTime createdAt;

  DateTime? finishedAt;

  int recipients;

  int reached;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageRow &&
          other.id == id &&
          other.title == title &&
          other.audience == audience &&
          other.sms == sms &&
          other.createdAt == createdAt &&
          other.finishedAt == finishedAt &&
          other.recipients == recipients &&
          other.reached == reached;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (title.hashCode) +
      (audience.hashCode) +
      (sms.hashCode) +
      (createdAt.hashCode) +
      (finishedAt == null ? 0 : finishedAt!.hashCode) +
      (recipients.hashCode) +
      (reached.hashCode);

  @override
  String toString() =>
      'MessageRow[id=$id, title=$title, audience=$audience, sms=$sms, createdAt=$createdAt, finishedAt=$finishedAt, recipients=$recipients, reached=$reached]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'title'] = this.title;
    json[r'audience'] = this.audience;
    json[r'sms'] = this.sms;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.finishedAt != null) {
      json[r'finished_at'] = this.finishedAt!.toUtc().toIso8601String();
    } else {
      json[r'finished_at'] = null;
    }
    json[r'recipients'] = this.recipients;
    json[r'reached'] = this.reached;
    return json;
  }

  /// Returns a new [MessageRow] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MessageRow? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "MessageRow[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "MessageRow[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'),
            'Required key "MessageRow[title]" is missing from JSON.');
        assert(json[r'title'] != null,
            'Required key "MessageRow[title]" has a null value in JSON.');
        assert(json.containsKey(r'audience'),
            'Required key "MessageRow[audience]" is missing from JSON.');
        assert(json[r'audience'] != null,
            'Required key "MessageRow[audience]" has a null value in JSON.');
        assert(json.containsKey(r'sms'),
            'Required key "MessageRow[sms]" is missing from JSON.');
        assert(json[r'sms'] != null,
            'Required key "MessageRow[sms]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "MessageRow[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "MessageRow[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'finished_at'),
            'Required key "MessageRow[finished_at]" is missing from JSON.');
        assert(json.containsKey(r'recipients'),
            'Required key "MessageRow[recipients]" is missing from JSON.');
        assert(json[r'recipients'] != null,
            'Required key "MessageRow[recipients]" has a null value in JSON.');
        assert(json.containsKey(r'reached'),
            'Required key "MessageRow[reached]" is missing from JSON.');
        assert(json[r'reached'] != null,
            'Required key "MessageRow[reached]" has a null value in JSON.');
        return true;
      }());

      return MessageRow(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        audience: AudienceLabel.fromJson(json[r'audience'])!,
        sms: mapValueOfType<String>(json, r'sms')!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        finishedAt: mapDateTime(json, r'finished_at', r''),
        recipients: mapValueOfType<int>(json, r'recipients')!,
        reached: mapValueOfType<int>(json, r'reached')!,
      );
    }
    return null;
  }

  static List<MessageRow> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MessageRow>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MessageRow.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MessageRow> mapFromJson(dynamic json) {
    final map = <String, MessageRow>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MessageRow.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MessageRow-objects as value to a dart map
  static Map<String, List<MessageRow>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MessageRow>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MessageRow.listFromJson(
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
    'audience',
    'sms',
    'created_at',
    'finished_at',
    'recipients',
    'reached',
  };
}
