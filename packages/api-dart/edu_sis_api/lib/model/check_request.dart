//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CheckRequest {
  /// Returns a new [CheckRequest] instance.
  CheckRequest({
    required this.total,
    required this.average,
    required this.idLast4,
    required this.sha256,
  });

  int? total;

  double? average;

  String? idLast4;

  String? sha256;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CheckRequest &&
          other.total == total &&
          other.average == average &&
          other.idLast4 == idLast4 &&
          other.sha256 == sha256;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (total == null ? 0 : total!.hashCode) +
      (average == null ? 0 : average!.hashCode) +
      (idLast4 == null ? 0 : idLast4!.hashCode) +
      (sha256 == null ? 0 : sha256!.hashCode);

  @override
  String toString() =>
      'CheckRequest[total=$total, average=$average, idLast4=$idLast4, sha256=$sha256]';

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
    if (this.sha256 != null) {
      json[r'sha256'] = this.sha256;
    } else {
      json[r'sha256'] = null;
    }
    return json;
  }

  /// Returns a new [CheckRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CheckRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'total'),
            'Required key "CheckRequest[total]" is missing from JSON.');
        assert(json.containsKey(r'average'),
            'Required key "CheckRequest[average]" is missing from JSON.');
        assert(json.containsKey(r'id_last4'),
            'Required key "CheckRequest[id_last4]" is missing from JSON.');
        assert(json.containsKey(r'sha256'),
            'Required key "CheckRequest[sha256]" is missing from JSON.');
        return true;
      }());

      return CheckRequest(
        total: mapValueOfType<int>(json, r'total'),
        average: mapValueOfType<double>(json, r'average'),
        idLast4: mapValueOfType<String>(json, r'id_last4'),
        sha256: mapValueOfType<String>(json, r'sha256'),
      );
    }
    return null;
  }

  static List<CheckRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CheckRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CheckRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CheckRequest> mapFromJson(dynamic json) {
    final map = <String, CheckRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CheckRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CheckRequest-objects as value to a dart map
  static Map<String, List<CheckRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CheckRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CheckRequest.listFromJson(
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
    'sha256',
  };
}
