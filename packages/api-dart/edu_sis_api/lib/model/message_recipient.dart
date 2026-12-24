//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessageRecipient {
  /// Returns a new [MessageRecipient] instance.
  MessageRecipient({
    required this.profileId,
    required this.name,
    this.students = const [],
    required this.state,
    required this.note,
    required this.at,
  });

  String profileId;

  LocalizedText name;

  List<LocalizedText> students;

  String state;

  String? note;

  DateTime? at;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessageRecipient &&
          other.profileId == profileId &&
          other.name == name &&
          _deepEquality.equals(other.students, students) &&
          other.state == state &&
          other.note == note &&
          other.at == at;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (profileId.hashCode) +
      (name.hashCode) +
      (students.hashCode) +
      (state.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (at == null ? 0 : at!.hashCode);

  @override
  String toString() =>
      'MessageRecipient[profileId=$profileId, name=$name, students=$students, state=$state, note=$note, at=$at]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'profile_id'] = this.profileId;
    json[r'name'] = this.name;
    json[r'students'] = this.students;
    json[r'state'] = this.state;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    if (this.at != null) {
      json[r'at'] = this.at!.toUtc().toIso8601String();
    } else {
      json[r'at'] = null;
    }
    return json;
  }

  /// Returns a new [MessageRecipient] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MessageRecipient? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'profile_id'),
            'Required key "MessageRecipient[profile_id]" is missing from JSON.');
        assert(json[r'profile_id'] != null,
            'Required key "MessageRecipient[profile_id]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "MessageRecipient[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "MessageRecipient[name]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "MessageRecipient[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "MessageRecipient[students]" has a null value in JSON.');
        assert(json.containsKey(r'state'),
            'Required key "MessageRecipient[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "MessageRecipient[state]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "MessageRecipient[note]" is missing from JSON.');
        assert(json.containsKey(r'at'),
            'Required key "MessageRecipient[at]" is missing from JSON.');
        return true;
      }());

      return MessageRecipient(
        profileId: mapValueOfType<String>(json, r'profile_id')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        students: LocalizedText.listFromJson(json[r'students']),
        state: mapValueOfType<String>(json, r'state')!,
        note: mapValueOfType<String>(json, r'note'),
        at: mapDateTime(json, r'at', r''),
      );
    }
    return null;
  }

  static List<MessageRecipient> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MessageRecipient>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MessageRecipient.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MessageRecipient> mapFromJson(dynamic json) {
    final map = <String, MessageRecipient>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MessageRecipient.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MessageRecipient-objects as value to a dart map
  static Map<String, List<MessageRecipient>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MessageRecipient>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MessageRecipient.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'profile_id',
    'name',
    'students',
    'state',
    'note',
    'at',
  };
}
