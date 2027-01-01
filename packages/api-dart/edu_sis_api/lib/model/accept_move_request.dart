//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AcceptMoveRequest {
  /// Returns a new [AcceptMoveRequest] instance.
  AcceptMoveRequest({
    required this.version,
    required this.gradeId,
    required this.sectionId,
    required this.firstDay,
    this.campusId,
  });

  int? version;

  String? gradeId;

  String? sectionId;

  DateTime? firstDay;

  String? campusId;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AcceptMoveRequest &&
          other.version == version &&
          other.gradeId == gradeId &&
          other.sectionId == sectionId &&
          other.firstDay == firstDay &&
          other.campusId == campusId;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (version == null ? 0 : version!.hashCode) +
      (gradeId == null ? 0 : gradeId!.hashCode) +
      (sectionId == null ? 0 : sectionId!.hashCode) +
      (firstDay == null ? 0 : firstDay!.hashCode) +
      (campusId == null ? 0 : campusId!.hashCode);

  @override
  String toString() =>
      'AcceptMoveRequest[version=$version, gradeId=$gradeId, sectionId=$sectionId, firstDay=$firstDay, campusId=$campusId]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.version != null) {
      json[r'version'] = this.version;
    } else {
      json[r'version'] = null;
    }
    if (this.gradeId != null) {
      json[r'grade_id'] = this.gradeId;
    } else {
      json[r'grade_id'] = null;
    }
    if (this.sectionId != null) {
      json[r'section_id'] = this.sectionId;
    } else {
      json[r'section_id'] = null;
    }
    if (this.firstDay != null) {
      json[r'first_day'] = _dateFormatter.format(this.firstDay!);
    } else {
      json[r'first_day'] = null;
    }
    if (this.campusId != null) {
      json[r'campus_id'] = this.campusId;
    } else {
      json[r'campus_id'] = null;
    }
    return json;
  }

  /// Returns a new [AcceptMoveRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AcceptMoveRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'version'),
            'Required key "AcceptMoveRequest[version]" is missing from JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "AcceptMoveRequest[grade_id]" is missing from JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "AcceptMoveRequest[section_id]" is missing from JSON.');
        assert(json.containsKey(r'first_day'),
            'Required key "AcceptMoveRequest[first_day]" is missing from JSON.');
        return true;
      }());

      return AcceptMoveRequest(
        version: mapValueOfType<int>(json, r'version'),
        gradeId: mapValueOfType<String>(json, r'grade_id'),
        sectionId: mapValueOfType<String>(json, r'section_id'),
        firstDay: mapDateTime(json, r'first_day', r''),
        campusId: mapValueOfType<String>(json, r'campus_id'),
      );
    }
    return null;
  }

  static List<AcceptMoveRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AcceptMoveRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AcceptMoveRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AcceptMoveRequest> mapFromJson(dynamic json) {
    final map = <String, AcceptMoveRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AcceptMoveRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AcceptMoveRequest-objects as value to a dart map
  static Map<String, List<AcceptMoveRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AcceptMoveRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AcceptMoveRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'version',
    'grade_id',
    'section_id',
    'first_day',
  };
}
