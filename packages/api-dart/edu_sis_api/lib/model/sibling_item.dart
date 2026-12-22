//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SiblingItem {
  /// Returns a new [SiblingItem] instance.
  SiblingItem({
    required this.studentId,
    required this.legalName,
    required this.grade,
    required this.rank,
  });

  String studentId;

  LocalizedText legalName;

  GradeBrief? grade;

  int? rank;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SiblingItem &&
          other.studentId == studentId &&
          other.legalName == legalName &&
          other.grade == grade &&
          other.rank == rank;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (legalName.hashCode) +
      (grade == null ? 0 : grade!.hashCode) +
      (rank == null ? 0 : rank!.hashCode);

  @override
  String toString() =>
      'SiblingItem[studentId=$studentId, legalName=$legalName, grade=$grade, rank=$rank]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'legal_name'] = this.legalName;
    if (this.grade != null) {
      json[r'grade'] = this.grade;
    } else {
      json[r'grade'] = null;
    }
    if (this.rank != null) {
      json[r'rank'] = this.rank;
    } else {
      json[r'rank'] = null;
    }
    return json;
  }

  /// Returns a new [SiblingItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SiblingItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "SiblingItem[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "SiblingItem[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'legal_name'),
            'Required key "SiblingItem[legal_name]" is missing from JSON.');
        assert(json[r'legal_name'] != null,
            'Required key "SiblingItem[legal_name]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "SiblingItem[grade]" is missing from JSON.');
        assert(json.containsKey(r'rank'),
            'Required key "SiblingItem[rank]" is missing from JSON.');
        return true;
      }());

      return SiblingItem(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        legalName: LocalizedText.fromJson(json[r'legal_name'])!,
        grade: GradeBrief.fromJson(json[r'grade']),
        rank: mapValueOfType<int>(json, r'rank'),
      );
    }
    return null;
  }

  static List<SiblingItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SiblingItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SiblingItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SiblingItem> mapFromJson(dynamic json) {
    final map = <String, SiblingItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SiblingItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SiblingItem-objects as value to a dart map
  static Map<String, List<SiblingItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SiblingItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SiblingItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'legal_name',
    'grade',
    'rank',
  };
}
