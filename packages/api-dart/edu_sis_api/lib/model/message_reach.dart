//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessageReach {
  /// Returns a new [MessageReach] instance.
  MessageReach({
    required this.waiting,
    required this.read,
    required this.app,
    required this.sms,
    required this.missed,
  });

  int waiting;

  int read;

  int app;

  int sms;

  int missed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageReach &&
          other.waiting == waiting &&
          other.read == read &&
          other.app == app &&
          other.sms == sms &&
          other.missed == missed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (waiting.hashCode) +
      (read.hashCode) +
      (app.hashCode) +
      (sms.hashCode) +
      (missed.hashCode);

  @override
  String toString() =>
      'MessageReach[waiting=$waiting, read=$read, app=$app, sms=$sms, missed=$missed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'waiting'] = this.waiting;
    json[r'read'] = this.read;
    json[r'app'] = this.app;
    json[r'sms'] = this.sms;
    json[r'missed'] = this.missed;
    return json;
  }

  /// Returns a new [MessageReach] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MessageReach? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'waiting'),
            'Required key "MessageReach[waiting]" is missing from JSON.');
        assert(json[r'waiting'] != null,
            'Required key "MessageReach[waiting]" has a null value in JSON.');
        assert(json.containsKey(r'read'),
            'Required key "MessageReach[read]" is missing from JSON.');
        assert(json[r'read'] != null,
            'Required key "MessageReach[read]" has a null value in JSON.');
        assert(json.containsKey(r'app'),
            'Required key "MessageReach[app]" is missing from JSON.');
        assert(json[r'app'] != null,
            'Required key "MessageReach[app]" has a null value in JSON.');
        assert(json.containsKey(r'sms'),
            'Required key "MessageReach[sms]" is missing from JSON.');
        assert(json[r'sms'] != null,
            'Required key "MessageReach[sms]" has a null value in JSON.');
        assert(json.containsKey(r'missed'),
            'Required key "MessageReach[missed]" is missing from JSON.');
        assert(json[r'missed'] != null,
            'Required key "MessageReach[missed]" has a null value in JSON.');
        return true;
      }());

      return MessageReach(
        waiting: mapValueOfType<int>(json, r'waiting')!,
        read: mapValueOfType<int>(json, r'read')!,
        app: mapValueOfType<int>(json, r'app')!,
        sms: mapValueOfType<int>(json, r'sms')!,
        missed: mapValueOfType<int>(json, r'missed')!,
      );
    }
    return null;
  }

  static List<MessageReach> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MessageReach>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MessageReach.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MessageReach> mapFromJson(dynamic json) {
    final map = <String, MessageReach>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MessageReach.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MessageReach-objects as value to a dart map
  static Map<String, List<MessageReach>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MessageReach>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MessageReach.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'waiting',
    'read',
    'app',
    'sms',
    'missed',
  };
}
