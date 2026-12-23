//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class InboxItem {
  /// Returns a new [InboxItem] instance.
  InboxItem({
    required this.id,
    required this.category,
    required this.template,
    required this.title,
    required this.body,
    this.refs = const {},
    required this.sentAt,
    required this.read,
  });

  String id;

  String category;

  String template;

  LocalizedText title;

  LocalizedText body;

  Map<String, String> refs;

  DateTime sentAt;

  bool read;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is InboxItem &&
          other.id == id &&
          other.category == category &&
          other.template == template &&
          other.title == title &&
          other.body == body &&
          _deepEquality.equals(other.refs, refs) &&
          other.sentAt == sentAt &&
          other.read == read;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (category.hashCode) +
      (template.hashCode) +
      (title.hashCode) +
      (body.hashCode) +
      (refs.hashCode) +
      (sentAt.hashCode) +
      (read.hashCode);

  @override
  String toString() =>
      'InboxItem[id=$id, category=$category, template=$template, title=$title, body=$body, refs=$refs, sentAt=$sentAt, read=$read]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'category'] = this.category;
    json[r'template'] = this.template;
    json[r'title'] = this.title;
    json[r'body'] = this.body;
    json[r'refs'] = this.refs;
    json[r'sent_at'] = this.sentAt.toUtc().toIso8601String();
    json[r'read'] = this.read;
    return json;
  }

  /// Returns a new [InboxItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static InboxItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "InboxItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "InboxItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'category'),
            'Required key "InboxItem[category]" is missing from JSON.');
        assert(json[r'category'] != null,
            'Required key "InboxItem[category]" has a null value in JSON.');
        assert(json.containsKey(r'template'),
            'Required key "InboxItem[template]" is missing from JSON.');
        assert(json[r'template'] != null,
            'Required key "InboxItem[template]" has a null value in JSON.');
        assert(json.containsKey(r'title'),
            'Required key "InboxItem[title]" is missing from JSON.');
        assert(json[r'title'] != null,
            'Required key "InboxItem[title]" has a null value in JSON.');
        assert(json.containsKey(r'body'),
            'Required key "InboxItem[body]" is missing from JSON.');
        assert(json[r'body'] != null,
            'Required key "InboxItem[body]" has a null value in JSON.');
        assert(json.containsKey(r'refs'),
            'Required key "InboxItem[refs]" is missing from JSON.');
        assert(json[r'refs'] != null,
            'Required key "InboxItem[refs]" has a null value in JSON.');
        assert(json.containsKey(r'sent_at'),
            'Required key "InboxItem[sent_at]" is missing from JSON.');
        assert(json[r'sent_at'] != null,
            'Required key "InboxItem[sent_at]" has a null value in JSON.');
        assert(json.containsKey(r'read'),
            'Required key "InboxItem[read]" is missing from JSON.');
        assert(json[r'read'] != null,
            'Required key "InboxItem[read]" has a null value in JSON.');
        return true;
      }());

      return InboxItem(
        id: mapValueOfType<String>(json, r'id')!,
        category: mapValueOfType<String>(json, r'category')!,
        template: mapValueOfType<String>(json, r'template')!,
        title: LocalizedText.fromJson(json[r'title'])!,
        body: LocalizedText.fromJson(json[r'body'])!,
        refs: mapCastOfType<String, String>(json, r'refs')!,
        sentAt: mapDateTime(json, r'sent_at', r'')!,
        read: mapValueOfType<bool>(json, r'read')!,
      );
    }
    return null;
  }

  static List<InboxItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <InboxItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = InboxItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, InboxItem> mapFromJson(dynamic json) {
    final map = <String, InboxItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = InboxItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of InboxItem-objects as value to a dart map
  static Map<String, List<InboxItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<InboxItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = InboxItem.listFromJson(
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
    'category',
    'template',
    'title',
    'body',
    'refs',
    'sent_at',
    'read',
  };
}
