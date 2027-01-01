//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RetakeMark {
  /// Returns a new [RetakeMark] instance.
  RetakeMark({
    required this.retakeId,
    required this.score,
    required this.isAbsent,
  });

  String retakeId;

  double? score;

  bool isAbsent;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RetakeMark &&
          other.retakeId == retakeId &&
          other.score == score &&
          other.isAbsent == isAbsent;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (retakeId.hashCode) +
      (score == null ? 0 : score!.hashCode) +
      (isAbsent.hashCode);

  @override
  String toString() =>
      'RetakeMark[retakeId=$retakeId, score=$score, isAbsent=$isAbsent]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'retake_id'] = this.retakeId;
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    json[r'is_absent'] = this.isAbsent;
    return json;
  }

  /// Returns a new [RetakeMark] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RetakeMark? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'retake_id'),
            'Required key "RetakeMark[retake_id]" is missing from JSON.');
        assert(json[r'retake_id'] != null,
            'Required key "RetakeMark[retake_id]" has a null value in JSON.');
        assert(json.containsKey(r'score'),
            'Required key "RetakeMark[score]" is missing from JSON.');
        assert(json.containsKey(r'is_absent'),
            'Required key "RetakeMark[is_absent]" is missing from JSON.');
        assert(json[r'is_absent'] != null,
            'Required key "RetakeMark[is_absent]" has a null value in JSON.');
        return true;
      }());

      return RetakeMark(
        retakeId: mapValueOfType<String>(json, r'retake_id')!,
        score: mapValueOfType<double>(json, r'score'),
        isAbsent: mapValueOfType<bool>(json, r'is_absent')!,
      );
    }
    return null;
  }

  static List<RetakeMark> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RetakeMark>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RetakeMark.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RetakeMark> mapFromJson(dynamic json) {
    final map = <String, RetakeMark>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RetakeMark.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RetakeMark-objects as value to a dart map
  static Map<String, List<RetakeMark>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RetakeMark>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RetakeMark.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'retake_id',
    'score',
    'is_absent',
  };
}
