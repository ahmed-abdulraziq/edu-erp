//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StageInfo {
  /// Returns a new [StageInfo] instance.
  StageInfo({
    required this.state,
    required this.reason,
    required this.since,
    required this.until,
    required this.holdUntil,
    required this.holdReason,
    required this.overdue,
    required this.dataKeptUntil,
  });

  String state;

  String reason;

  DateTime since;

  DateTime? until;

  DateTime? holdUntil;

  String? holdReason;

  double overdue;

  DateTime? dataKeptUntil;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StageInfo &&
          other.state == state &&
          other.reason == reason &&
          other.since == since &&
          other.until == until &&
          other.holdUntil == holdUntil &&
          other.holdReason == holdReason &&
          other.overdue == overdue &&
          other.dataKeptUntil == dataKeptUntil;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (state.hashCode) +
      (reason.hashCode) +
      (since.hashCode) +
      (until == null ? 0 : until!.hashCode) +
      (holdUntil == null ? 0 : holdUntil!.hashCode) +
      (holdReason == null ? 0 : holdReason!.hashCode) +
      (overdue.hashCode) +
      (dataKeptUntil == null ? 0 : dataKeptUntil!.hashCode);

  @override
  String toString() =>
      'StageInfo[state=$state, reason=$reason, since=$since, until=$until, holdUntil=$holdUntil, holdReason=$holdReason, overdue=$overdue, dataKeptUntil=$dataKeptUntil]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'state'] = this.state;
    json[r'reason'] = this.reason;
    json[r'since'] = _dateFormatter.format(this.since);
    if (this.until != null) {
      json[r'until'] = _dateFormatter.format(this.until!);
    } else {
      json[r'until'] = null;
    }
    if (this.holdUntil != null) {
      json[r'hold_until'] = _dateFormatter.format(this.holdUntil!);
    } else {
      json[r'hold_until'] = null;
    }
    if (this.holdReason != null) {
      json[r'hold_reason'] = this.holdReason;
    } else {
      json[r'hold_reason'] = null;
    }
    json[r'overdue'] = this.overdue;
    if (this.dataKeptUntil != null) {
      json[r'data_kept_until'] = _dateFormatter.format(this.dataKeptUntil!);
    } else {
      json[r'data_kept_until'] = null;
    }
    return json;
  }

  /// Returns a new [StageInfo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StageInfo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'state'),
            'Required key "StageInfo[state]" is missing from JSON.');
        assert(json[r'state'] != null,
            'Required key "StageInfo[state]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "StageInfo[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "StageInfo[reason]" has a null value in JSON.');
        assert(json.containsKey(r'since'),
            'Required key "StageInfo[since]" is missing from JSON.');
        assert(json[r'since'] != null,
            'Required key "StageInfo[since]" has a null value in JSON.');
        assert(json.containsKey(r'until'),
            'Required key "StageInfo[until]" is missing from JSON.');
        assert(json.containsKey(r'hold_until'),
            'Required key "StageInfo[hold_until]" is missing from JSON.');
        assert(json.containsKey(r'hold_reason'),
            'Required key "StageInfo[hold_reason]" is missing from JSON.');
        assert(json.containsKey(r'overdue'),
            'Required key "StageInfo[overdue]" is missing from JSON.');
        assert(json[r'overdue'] != null,
            'Required key "StageInfo[overdue]" has a null value in JSON.');
        assert(json.containsKey(r'data_kept_until'),
            'Required key "StageInfo[data_kept_until]" is missing from JSON.');
        return true;
      }());

      return StageInfo(
        state: mapValueOfType<String>(json, r'state')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        since: mapDateTime(json, r'since', r'')!,
        until: mapDateTime(json, r'until', r''),
        holdUntil: mapDateTime(json, r'hold_until', r''),
        holdReason: mapValueOfType<String>(json, r'hold_reason'),
        overdue: mapValueOfType<double>(json, r'overdue')!,
        dataKeptUntil: mapDateTime(json, r'data_kept_until', r''),
      );
    }
    return null;
  }

  static List<StageInfo> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StageInfo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StageInfo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StageInfo> mapFromJson(dynamic json) {
    final map = <String, StageInfo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StageInfo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StageInfo-objects as value to a dart map
  static Map<String, List<StageInfo>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StageInfo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StageInfo.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'state',
    'reason',
    'since',
    'until',
    'hold_until',
    'hold_reason',
    'overdue',
    'data_kept_until',
  };
}
