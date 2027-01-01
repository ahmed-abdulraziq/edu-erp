//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GuideStep {
  /// Returns a new [GuideStep] instance.
  GuideStep({
    required this.code,
    required this.done,
    this.count,
    this.total,
  });

  String code;

  bool done;

  int? count;

  int? total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GuideStep &&
          other.code == code &&
          other.done == done &&
          other.count == count &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (done.hashCode) +
      (count == null ? 0 : count!.hashCode) +
      (total == null ? 0 : total!.hashCode);

  @override
  String toString() =>
      'GuideStep[code=$code, done=$done, count=$count, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'done'] = this.done;
    if (this.count != null) {
      json[r'count'] = this.count;
    } else {
      json[r'count'] = null;
    }
    if (this.total != null) {
      json[r'total'] = this.total;
    } else {
      json[r'total'] = null;
    }
    return json;
  }

  /// Returns a new [GuideStep] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GuideStep? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "GuideStep[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "GuideStep[code]" has a null value in JSON.');
        assert(json.containsKey(r'done'),
            'Required key "GuideStep[done]" is missing from JSON.');
        assert(json[r'done'] != null,
            'Required key "GuideStep[done]" has a null value in JSON.');
        return true;
      }());

      return GuideStep(
        code: mapValueOfType<String>(json, r'code')!,
        done: mapValueOfType<bool>(json, r'done')!,
        count: mapValueOfType<int>(json, r'count'),
        total: mapValueOfType<int>(json, r'total'),
      );
    }
    return null;
  }

  static List<GuideStep> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GuideStep>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GuideStep.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GuideStep> mapFromJson(dynamic json) {
    final map = <String, GuideStep>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GuideStep.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GuideStep-objects as value to a dart map
  static Map<String, List<GuideStep>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GuideStep>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GuideStep.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'done',
  };
}
