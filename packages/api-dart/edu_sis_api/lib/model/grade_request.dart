//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeRequest {
  /// Returns a new [GradeRequest] instance.
  GradeRequest({
    required this.stageId,
    required this.code,
    required this.order,
    required this.name,
  });

  String? stageId;

  String? code;

  int? order;

  LocalizedText? name;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeRequest &&
          other.stageId == stageId &&
          other.code == code &&
          other.order == order &&
          other.name == name;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (stageId == null ? 0 : stageId!.hashCode) +
      (code == null ? 0 : code!.hashCode) +
      (order == null ? 0 : order!.hashCode) +
      (name == null ? 0 : name!.hashCode);

  @override
  String toString() =>
      'GradeRequest[stageId=$stageId, code=$code, order=$order, name=$name]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.stageId != null) {
      json[r'stage_id'] = this.stageId;
    } else {
      json[r'stage_id'] = null;
    }
    if (this.code != null) {
      json[r'code'] = this.code;
    } else {
      json[r'code'] = null;
    }
    if (this.order != null) {
      json[r'order'] = this.order;
    } else {
      json[r'order'] = null;
    }
    if (this.name != null) {
      json[r'name'] = this.name;
    } else {
      json[r'name'] = null;
    }
    return json;
  }

  /// Returns a new [GradeRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'stage_id'),
            'Required key "GradeRequest[stage_id]" is missing from JSON.');
        assert(json.containsKey(r'code'),
            'Required key "GradeRequest[code]" is missing from JSON.');
        assert(json.containsKey(r'order'),
            'Required key "GradeRequest[order]" is missing from JSON.');
        assert(json.containsKey(r'name'),
            'Required key "GradeRequest[name]" is missing from JSON.');
        return true;
      }());

      return GradeRequest(
        stageId: mapValueOfType<String>(json, r'stage_id'),
        code: mapValueOfType<String>(json, r'code'),
        order: mapValueOfType<int>(json, r'order'),
        name: LocalizedText.fromJson(json[r'name']),
      );
    }
    return null;
  }

  static List<GradeRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeRequest> mapFromJson(dynamic json) {
    final map = <String, GradeRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeRequest-objects as value to a dart map
  static Map<String, List<GradeRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'stage_id',
    'code',
    'order',
    'name',
  };
}
