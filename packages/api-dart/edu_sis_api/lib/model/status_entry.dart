//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StatusEntry {
  /// Returns a new [StatusEntry] instance.
  StatusEntry({
    required this.fromStatus,
    required this.toStatus,
    required this.effectiveDate,
    required this.reasonCode,
    required this.note,
    required this.recordedAt,
  });

  String? fromStatus;

  String toStatus;

  DateTime effectiveDate;

  String? reasonCode;

  String? note;

  DateTime recordedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StatusEntry &&
          other.fromStatus == fromStatus &&
          other.toStatus == toStatus &&
          other.effectiveDate == effectiveDate &&
          other.reasonCode == reasonCode &&
          other.note == note &&
          other.recordedAt == recordedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (fromStatus == null ? 0 : fromStatus!.hashCode) +
      (toStatus.hashCode) +
      (effectiveDate.hashCode) +
      (reasonCode == null ? 0 : reasonCode!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (recordedAt.hashCode);

  @override
  String toString() =>
      'StatusEntry[fromStatus=$fromStatus, toStatus=$toStatus, effectiveDate=$effectiveDate, reasonCode=$reasonCode, note=$note, recordedAt=$recordedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.fromStatus != null) {
      json[r'from_status'] = this.fromStatus;
    } else {
      json[r'from_status'] = null;
    }
    json[r'to_status'] = this.toStatus;
    json[r'effective_date'] = _dateFormatter.format(this.effectiveDate);
    if (this.reasonCode != null) {
      json[r'reason_code'] = this.reasonCode;
    } else {
      json[r'reason_code'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'recorded_at'] = this.recordedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [StatusEntry] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StatusEntry? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'from_status'),
            'Required key "StatusEntry[from_status]" is missing from JSON.');
        assert(json.containsKey(r'to_status'),
            'Required key "StatusEntry[to_status]" is missing from JSON.');
        assert(json[r'to_status'] != null,
            'Required key "StatusEntry[to_status]" has a null value in JSON.');
        assert(json.containsKey(r'effective_date'),
            'Required key "StatusEntry[effective_date]" is missing from JSON.');
        assert(json[r'effective_date'] != null,
            'Required key "StatusEntry[effective_date]" has a null value in JSON.');
        assert(json.containsKey(r'reason_code'),
            'Required key "StatusEntry[reason_code]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "StatusEntry[note]" is missing from JSON.');
        assert(json.containsKey(r'recorded_at'),
            'Required key "StatusEntry[recorded_at]" is missing from JSON.');
        assert(json[r'recorded_at'] != null,
            'Required key "StatusEntry[recorded_at]" has a null value in JSON.');
        return true;
      }());

      return StatusEntry(
        fromStatus: mapValueOfType<String>(json, r'from_status'),
        toStatus: mapValueOfType<String>(json, r'to_status')!,
        effectiveDate: mapDateTime(json, r'effective_date', r'')!,
        reasonCode: mapValueOfType<String>(json, r'reason_code'),
        note: mapValueOfType<String>(json, r'note'),
        recordedAt: mapDateTime(json, r'recorded_at', r'')!,
      );
    }
    return null;
  }

  static List<StatusEntry> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StatusEntry>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StatusEntry.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StatusEntry> mapFromJson(dynamic json) {
    final map = <String, StatusEntry>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StatusEntry.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StatusEntry-objects as value to a dart map
  static Map<String, List<StatusEntry>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StatusEntry>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StatusEntry.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'from_status',
    'to_status',
    'effective_date',
    'reason_code',
    'note',
    'recorded_at',
  };
}
