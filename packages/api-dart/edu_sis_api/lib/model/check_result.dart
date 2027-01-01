//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckResult {
  /// Returns a new [CheckResult] instance.
  CheckResult({
    required this.total,
    required this.average,
    required this.idLast4,
    required this.file,
  });

  bool? total;

  bool? average;

  bool? idLast4;

  bool? file;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CheckResult &&
          other.total == total &&
          other.average == average &&
          other.idLast4 == idLast4 &&
          other.file == file;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (total == null ? 0 : total!.hashCode) +
      (average == null ? 0 : average!.hashCode) +
      (idLast4 == null ? 0 : idLast4!.hashCode) +
      (file == null ? 0 : file!.hashCode);

  @override
  String toString() =>
      'CheckResult[total=$total, average=$average, idLast4=$idLast4, file=$file]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.total != null) {
      json[r'total'] = this.total;
    } else {
      json[r'total'] = null;
    }
    if (this.average != null) {
      json[r'average'] = this.average;
    } else {
      json[r'average'] = null;
    }
    if (this.idLast4 != null) {
      json[r'id_last4'] = this.idLast4;
    } else {
      json[r'id_last4'] = null;
    }
    if (this.file != null) {
      json[r'file'] = this.file;
    } else {
      json[r'file'] = null;
    }
    return json;
  }

  /// Returns a new [CheckResult] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckResult? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'total'),
            'Required key "CheckResult[total]" is missing from JSON.');
        assert(json.containsKey(r'average'),
            'Required key "CheckResult[average]" is missing from JSON.');
        assert(json.containsKey(r'id_last4'),
            'Required key "CheckResult[id_last4]" is missing from JSON.');
        assert(json.containsKey(r'file'),
            'Required key "CheckResult[file]" is missing from JSON.');
        return true;
      }());

      return CheckResult(
        total: mapValueOfType<bool>(json, r'total'),
        average: mapValueOfType<bool>(json, r'average'),
        idLast4: mapValueOfType<bool>(json, r'id_last4'),
        file: mapValueOfType<bool>(json, r'file'),
      );
    }
    return null;
  }

  static List<CheckResult> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CheckResult>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckResult.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckResult> mapFromJson(dynamic json) {
    final map = <String, CheckResult>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckResult.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckResult-objects as value to a dart map
  static Map<String, List<CheckResult>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CheckResult>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckResult.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'total',
    'average',
    'id_last4',
    'file',
  };
}
