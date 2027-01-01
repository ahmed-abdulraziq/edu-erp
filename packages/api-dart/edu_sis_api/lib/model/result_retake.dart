//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ResultRetake {
  /// Returns a new [ResultRetake] instance.
  ResultRetake({
    required this.termId,
    required this.termCode,
    required this.reason,
    required this.outOf,
    required this.kept,
  });

  String termId;

  String termCode;

  String reason;

  int outOf;

  double kept;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ResultRetake &&
          other.termId == termId &&
          other.termCode == termCode &&
          other.reason == reason &&
          other.outOf == outOf &&
          other.kept == kept;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (termId.hashCode) +
      (termCode.hashCode) +
      (reason.hashCode) +
      (outOf.hashCode) +
      (kept.hashCode);

  @override
  String toString() =>
      'ResultRetake[termId=$termId, termCode=$termCode, reason=$reason, outOf=$outOf, kept=$kept]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'term_id'] = this.termId;
    json[r'term_code'] = this.termCode;
    json[r'reason'] = this.reason;
    json[r'out_of'] = this.outOf;
    json[r'kept'] = this.kept;
    return json;
  }

  /// Returns a new [ResultRetake] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ResultRetake? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'term_id'),
            'Required key "ResultRetake[term_id]" is missing from JSON.');
        assert(json[r'term_id'] != null,
            'Required key "ResultRetake[term_id]" has a null value in JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "ResultRetake[term_code]" is missing from JSON.');
        assert(json[r'term_code'] != null,
            'Required key "ResultRetake[term_code]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "ResultRetake[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "ResultRetake[reason]" has a null value in JSON.');
        assert(json.containsKey(r'out_of'),
            'Required key "ResultRetake[out_of]" is missing from JSON.');
        assert(json[r'out_of'] != null,
            'Required key "ResultRetake[out_of]" has a null value in JSON.');
        assert(json.containsKey(r'kept'),
            'Required key "ResultRetake[kept]" is missing from JSON.');
        assert(json[r'kept'] != null,
            'Required key "ResultRetake[kept]" has a null value in JSON.');
        return true;
      }());

      return ResultRetake(
        termId: mapValueOfType<String>(json, r'term_id')!,
        termCode: mapValueOfType<String>(json, r'term_code')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        outOf: mapValueOfType<int>(json, r'out_of')!,
        kept: mapValueOfType<double>(json, r'kept')!,
      );
    }
    return null;
  }

  static List<ResultRetake> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ResultRetake>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ResultRetake.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ResultRetake> mapFromJson(dynamic json) {
    final map = <String, ResultRetake>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ResultRetake.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ResultRetake-objects as value to a dart map
  static Map<String, List<ResultRetake>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ResultRetake>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ResultRetake.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'term_id',
    'term_code',
    'reason',
    'out_of',
    'kept',
  };
}
