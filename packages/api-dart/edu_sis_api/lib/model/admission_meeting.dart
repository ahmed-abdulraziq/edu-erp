//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionMeeting {
  /// Returns a new [AdmissionMeeting] instance.
  AdmissionMeeting({
    required this.id,
    required this.kind,
    required this.startsAt,
    required this.place,
    required this.status,
    required this.resultNote,
  });

  String id;

  String kind;

  DateTime startsAt;

  String place;

  String status;

  String? resultNote;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdmissionMeeting &&
          other.id == id &&
          other.kind == kind &&
          other.startsAt == startsAt &&
          other.place == place &&
          other.status == status &&
          other.resultNote == resultNote;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (kind.hashCode) +
      (startsAt.hashCode) +
      (place.hashCode) +
      (status.hashCode) +
      (resultNote == null ? 0 : resultNote!.hashCode);

  @override
  String toString() =>
      'AdmissionMeeting[id=$id, kind=$kind, startsAt=$startsAt, place=$place, status=$status, resultNote=$resultNote]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'starts_at'] = this.startsAt.toUtc().toIso8601String();
    json[r'place'] = this.place;
    json[r'status'] = this.status;
    if (this.resultNote != null) {
      json[r'result_note'] = this.resultNote;
    } else {
      json[r'result_note'] = null;
    }
    return json;
  }

  /// Returns a new [AdmissionMeeting] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionMeeting? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "AdmissionMeeting[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "AdmissionMeeting[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "AdmissionMeeting[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "AdmissionMeeting[kind]" has a null value in JSON.');
        assert(json.containsKey(r'starts_at'),
            'Required key "AdmissionMeeting[starts_at]" is missing from JSON.');
        assert(json[r'starts_at'] != null,
            'Required key "AdmissionMeeting[starts_at]" has a null value in JSON.');
        assert(json.containsKey(r'place'),
            'Required key "AdmissionMeeting[place]" is missing from JSON.');
        assert(json[r'place'] != null,
            'Required key "AdmissionMeeting[place]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "AdmissionMeeting[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "AdmissionMeeting[status]" has a null value in JSON.');
        assert(json.containsKey(r'result_note'),
            'Required key "AdmissionMeeting[result_note]" is missing from JSON.');
        return true;
      }());

      return AdmissionMeeting(
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        startsAt: mapDateTime(json, r'starts_at', r'')!,
        place: mapValueOfType<String>(json, r'place')!,
        status: mapValueOfType<String>(json, r'status')!,
        resultNote: mapValueOfType<String>(json, r'result_note'),
      );
    }
    return null;
  }

  static List<AdmissionMeeting> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AdmissionMeeting>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionMeeting.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionMeeting> mapFromJson(dynamic json) {
    final map = <String, AdmissionMeeting>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionMeeting.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionMeeting-objects as value to a dart map
  static Map<String, List<AdmissionMeeting>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AdmissionMeeting>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionMeeting.listFromJson(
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
    'kind',
    'starts_at',
    'place',
    'status',
    'result_note',
  };
}
