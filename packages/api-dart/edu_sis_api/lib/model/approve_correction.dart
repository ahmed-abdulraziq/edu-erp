//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApproveCorrection {
  /// Returns a new [ApproveCorrection] instance.
  ApproveCorrection({
    required this.manual,
    required this.answer,
  });

  bool manual;

  String? answer;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApproveCorrection &&
          other.manual == manual &&
          other.answer == answer;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (manual.hashCode) + (answer == null ? 0 : answer!.hashCode);

  @override
  String toString() => 'ApproveCorrection[manual=$manual, answer=$answer]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'manual'] = this.manual;
    if (this.answer != null) {
      json[r'answer'] = this.answer;
    } else {
      json[r'answer'] = null;
    }
    return json;
  }

  /// Returns a new [ApproveCorrection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApproveCorrection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'manual'),
            'Required key "ApproveCorrection[manual]" is missing from JSON.');
        assert(json[r'manual'] != null,
            'Required key "ApproveCorrection[manual]" has a null value in JSON.');
        assert(json.containsKey(r'answer'),
            'Required key "ApproveCorrection[answer]" is missing from JSON.');
        return true;
      }());

      return ApproveCorrection(
        manual: mapValueOfType<bool>(json, r'manual')!,
        answer: mapValueOfType<String>(json, r'answer'),
      );
    }
    return null;
  }

  static List<ApproveCorrection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApproveCorrection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApproveCorrection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApproveCorrection> mapFromJson(dynamic json) {
    final map = <String, ApproveCorrection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApproveCorrection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApproveCorrection-objects as value to a dart map
  static Map<String, List<ApproveCorrection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApproveCorrection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApproveCorrection.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'manual',
    'answer',
  };
}
