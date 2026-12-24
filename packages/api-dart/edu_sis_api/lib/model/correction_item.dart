//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CorrectionItem {
  /// Returns a new [CorrectionItem] instance.
  CorrectionItem({
    required this.studentId,
    required this.student,
    required this.item,
    required this.old,
    required this.new_,
    required this.reason,
    required this.afterPublish,
    required this.by,
    required this.at,
  });

  String studentId;

  LocalizedText student;

  LocalizedText item;

  CorrectionValue? old;

  CorrectionValue new_;

  String reason;

  bool afterPublish;

  LocalizedText? by;

  DateTime at;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CorrectionItem &&
          other.studentId == studentId &&
          other.student == student &&
          other.item == item &&
          other.old == old &&
          other.new_ == new_ &&
          other.reason == reason &&
          other.afterPublish == afterPublish &&
          other.by == by &&
          other.at == at;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (student.hashCode) +
      (item.hashCode) +
      (old == null ? 0 : old!.hashCode) +
      (new_.hashCode) +
      (reason.hashCode) +
      (afterPublish.hashCode) +
      (by == null ? 0 : by!.hashCode) +
      (at.hashCode);

  @override
  String toString() =>
      'CorrectionItem[studentId=$studentId, student=$student, item=$item, old=$old, new_=$new_, reason=$reason, afterPublish=$afterPublish, by=$by, at=$at]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'student'] = this.student;
    json[r'item'] = this.item;
    if (this.old != null) {
      json[r'old'] = this.old;
    } else {
      json[r'old'] = null;
    }
    json[r'new'] = this.new_;
    json[r'reason'] = this.reason;
    json[r'after_publish'] = this.afterPublish;
    if (this.by != null) {
      json[r'by'] = this.by;
    } else {
      json[r'by'] = null;
    }
    json[r'at'] = this.at.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [CorrectionItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CorrectionItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "CorrectionItem[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "CorrectionItem[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "CorrectionItem[student]" is missing from JSON.');
        assert(json[r'student'] != null,
            'Required key "CorrectionItem[student]" has a null value in JSON.');
        assert(json.containsKey(r'item'),
            'Required key "CorrectionItem[item]" is missing from JSON.');
        assert(json[r'item'] != null,
            'Required key "CorrectionItem[item]" has a null value in JSON.');
        assert(json.containsKey(r'old'),
            'Required key "CorrectionItem[old]" is missing from JSON.');
        assert(json.containsKey(r'new'),
            'Required key "CorrectionItem[new]" is missing from JSON.');
        assert(json[r'new'] != null,
            'Required key "CorrectionItem[new]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "CorrectionItem[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "CorrectionItem[reason]" has a null value in JSON.');
        assert(json.containsKey(r'after_publish'),
            'Required key "CorrectionItem[after_publish]" is missing from JSON.');
        assert(json[r'after_publish'] != null,
            'Required key "CorrectionItem[after_publish]" has a null value in JSON.');
        assert(json.containsKey(r'by'),
            'Required key "CorrectionItem[by]" is missing from JSON.');
        assert(json.containsKey(r'at'),
            'Required key "CorrectionItem[at]" is missing from JSON.');
        assert(json[r'at'] != null,
            'Required key "CorrectionItem[at]" has a null value in JSON.');
        return true;
      }());

      return CorrectionItem(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        student: LocalizedText.fromJson(json[r'student'])!,
        item: LocalizedText.fromJson(json[r'item'])!,
        old: CorrectionValue.fromJson(json[r'old']),
        new_: CorrectionValue.fromJson(json[r'new'])!,
        reason: mapValueOfType<String>(json, r'reason')!,
        afterPublish: mapValueOfType<bool>(json, r'after_publish')!,
        by: LocalizedText.fromJson(json[r'by']),
        at: mapDateTime(json, r'at', r'')!,
      );
    }
    return null;
  }

  static List<CorrectionItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CorrectionItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CorrectionItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CorrectionItem> mapFromJson(dynamic json) {
    final map = <String, CorrectionItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CorrectionItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CorrectionItem-objects as value to a dart map
  static Map<String, List<CorrectionItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CorrectionItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CorrectionItem.listFromJson(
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
    'student',
    'item',
    'old',
    'new',
    'reason',
    'after_publish',
    'by',
    'at',
  };
}
