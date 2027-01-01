//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessageReport {
  /// Returns a new [MessageReport] instance.
  MessageReport({
    required this.id,
    required this.title,
    required this.titleEn,
    required this.text,
    required this.textEn,
    required this.audience,
    required this.bothGuardians,
    required this.sms,
    required this.createdBy,
    required this.createdAt,
    required this.finishedAt,
    required this.recipients,
    required this.reach,
    required this.smsParts,
    required this.costAccepted,
    required this.readsAsOf,
  });

  String id;

  String title;

  String? titleEn;

  String text;

  String? textEn;

  AudienceLabel audience;

  bool bothGuardians;

  String sms;

  LocalizedText createdBy;

  DateTime createdAt;

  DateTime? finishedAt;

  int recipients;

  MessageReach reach;

  int smsParts;

  double costAccepted;

  DateTime? readsAsOf;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageReport &&
          other.id == id &&
          other.title == title &&
          other.titleEn == titleEn &&
          other.text == text &&
          other.textEn == textEn &&
          other.audience == audience &&
          other.bothGuardians == bothGuardians &&
          other.sms == sms &&
          other.createdBy == createdBy &&
          other.createdAt == createdAt &&
          other.finishedAt == finishedAt &&
          other.recipients == recipients &&
          other.reach == reach &&
          other.smsParts == smsParts &&
          other.costAccepted == costAccepted &&
          other.readsAsOf == readsAsOf;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (title.hashCode) +
      (titleEn == null ? 0 : titleEn!.hashCode) +
      (text.hashCode) +
      (textEn == null ? 0 : textEn!.hashCode) +
      (audience.hashCode) +
      (bothGuardians.hashCode) +
      (sms.hashCode) +
      (createdBy.hashCode) +
      (createdAt.hashCode) +
      (finishedAt == null ? 0 : finishedAt!.hashCode) +
      (recipients.hashCode) +
      (reach.hashCode) +
      (smsParts.hashCode) +
      (costAccepted.hashCode) +
      (readsAsOf == null ? 0 : readsAsOf!.hashCode);

  @override
  String toString() =>
      'MessageReport[id=$id, title=$title, titleEn=$titleEn, text=$text, textEn=$textEn, audience=$audience, bothGuardians=$bothGuardians, sms=$sms, createdBy=$createdBy, createdAt=$createdAt, finishedAt=$finishedAt, recipients=$recipients, reach=$reach, smsParts=$smsParts, costAccepted=$costAccepted, readsAsOf=$readsAsOf]';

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
    json[r'both_guardians'] = this.bothGuardians;
    json[r'sms'] = this.sms;
    json[r'created_by'] = this.createdBy;
    json[r'created_at'] = this.createdAt.toUtc().toIso8601String();
    if (this.finishedAt != null) {
      json[r'finished_at'] = this.finishedAt!.toUtc().toIso8601String();
    } else {
      json[r'finished_at'] = null;
    }
    json[r'recipients'] = this.recipients;
    json[r'reach'] = this.reach;
    json[r'sms_parts'] = this.smsParts;
    json[r'cost_accepted'] = this.costAccepted;
    if (this.readsAsOf != null) {
      json[r'reads_as_of'] = this.readsAsOf!.toUtc().toIso8601String();
    } else {
      json[r'reads_as_of'] = null;
    }
    return json;
  }

  /// Returns a new [MessageReport] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MessageReport? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "MessageReport[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "MessageReport[id]" has a null value in JSON.');
        assert(json.containsKey(r'title'),
            'Required key "MessageReport[title]" is missing from JSON.');
        assert(json[r'title'] != null,
            'Required key "MessageReport[title]" has a null value in JSON.');
        assert(json.containsKey(r'title_en'),
            'Required key "MessageReport[title_en]" is missing from JSON.');
        assert(json.containsKey(r'text'),
            'Required key "MessageReport[text]" is missing from JSON.');
        assert(json[r'text'] != null,
            'Required key "MessageReport[text]" has a null value in JSON.');
        assert(json.containsKey(r'text_en'),
            'Required key "MessageReport[text_en]" is missing from JSON.');
        assert(json.containsKey(r'audience'),
            'Required key "MessageReport[audience]" is missing from JSON.');
        assert(json[r'audience'] != null,
            'Required key "MessageReport[audience]" has a null value in JSON.');
        assert(json.containsKey(r'both_guardians'),
            'Required key "MessageReport[both_guardians]" is missing from JSON.');
        assert(json[r'both_guardians'] != null,
            'Required key "MessageReport[both_guardians]" has a null value in JSON.');
        assert(json.containsKey(r'sms'),
            'Required key "MessageReport[sms]" is missing from JSON.');
        assert(json[r'sms'] != null,
            'Required key "MessageReport[sms]" has a null value in JSON.');
        assert(json.containsKey(r'created_by'),
            'Required key "MessageReport[created_by]" is missing from JSON.');
        assert(json[r'created_by'] != null,
            'Required key "MessageReport[created_by]" has a null value in JSON.');
        assert(json.containsKey(r'created_at'),
            'Required key "MessageReport[created_at]" is missing from JSON.');
        assert(json[r'created_at'] != null,
            'Required key "MessageReport[created_at]" has a null value in JSON.');
        assert(json.containsKey(r'finished_at'),
            'Required key "MessageReport[finished_at]" is missing from JSON.');
        assert(json.containsKey(r'recipients'),
            'Required key "MessageReport[recipients]" is missing from JSON.');
        assert(json[r'recipients'] != null,
            'Required key "MessageReport[recipients]" has a null value in JSON.');
        assert(json.containsKey(r'reach'),
            'Required key "MessageReport[reach]" is missing from JSON.');
        assert(json[r'reach'] != null,
            'Required key "MessageReport[reach]" has a null value in JSON.');
        assert(json.containsKey(r'sms_parts'),
            'Required key "MessageReport[sms_parts]" is missing from JSON.');
        assert(json[r'sms_parts'] != null,
            'Required key "MessageReport[sms_parts]" has a null value in JSON.');
        assert(json.containsKey(r'cost_accepted'),
            'Required key "MessageReport[cost_accepted]" is missing from JSON.');
        assert(json[r'cost_accepted'] != null,
            'Required key "MessageReport[cost_accepted]" has a null value in JSON.');
        assert(json.containsKey(r'reads_as_of'),
            'Required key "MessageReport[reads_as_of]" is missing from JSON.');
        return true;
      }());

      return MessageReport(
        id: mapValueOfType<String>(json, r'id')!,
        title: mapValueOfType<String>(json, r'title')!,
        titleEn: mapValueOfType<String>(json, r'title_en'),
        text: mapValueOfType<String>(json, r'text')!,
        textEn: mapValueOfType<String>(json, r'text_en'),
        audience: AudienceLabel.fromJson(json[r'audience'])!,
        bothGuardians: mapValueOfType<bool>(json, r'both_guardians')!,
        sms: mapValueOfType<String>(json, r'sms')!,
        createdBy: LocalizedText.fromJson(json[r'created_by'])!,
        createdAt: mapDateTime(json, r'created_at', r'')!,
        finishedAt: mapDateTime(json, r'finished_at', r''),
        recipients: mapValueOfType<int>(json, r'recipients')!,
        reach: MessageReach.fromJson(json[r'reach'])!,
        smsParts: mapValueOfType<int>(json, r'sms_parts')!,
        costAccepted: mapValueOfType<double>(json, r'cost_accepted')!,
        readsAsOf: mapDateTime(json, r'reads_as_of', r''),
      );
    }
    return null;
  }

  static List<MessageReport> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MessageReport>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MessageReport.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MessageReport> mapFromJson(dynamic json) {
    final map = <String, MessageReport>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MessageReport.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MessageReport-objects as value to a dart map
  static Map<String, List<MessageReport>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MessageReport>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MessageReport.listFromJson(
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
    'both_guardians',
    'sms',
    'created_by',
    'created_at',
    'finished_at',
    'recipients',
    'reach',
    'sms_parts',
    'cost_accepted',
    'reads_as_of',
  };
}
