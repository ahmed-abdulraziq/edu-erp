//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class RetakeItem {
  /// Returns a new [RetakeItem] instance.
  RetakeItem({
    required this.retakeId,
    required this.studentId,
    required this.student,
    required this.studentNumber,
    required this.sectionId,
    required this.sectionCode,
    required this.grade,
    required this.subject,
    required this.termCode,
    required this.round,
    required this.reason,
    required this.outOf,
    required this.kept,
    required this.score,
    required this.isAbsent,
    required this.mark,
    required this.status,
    required this.returnNote,
    required this.published,
    required this.mine,
  });

  String retakeId;

  String studentId;

  LocalizedText student;

  String studentNumber;

  String sectionId;

  String sectionCode;

  LocalizedText grade;

  LocalizedText subject;

  String termCode;

  String round;

  String reason;

  int outOf;

  double kept;

  double? score;

  bool isAbsent;

  int? mark;

  String status;

  String? returnNote;

  bool published;

  bool mine;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is RetakeItem &&
          other.retakeId == retakeId &&
          other.studentId == studentId &&
          other.student == student &&
          other.studentNumber == studentNumber &&
          other.sectionId == sectionId &&
          other.sectionCode == sectionCode &&
          other.grade == grade &&
          other.subject == subject &&
          other.termCode == termCode &&
          other.round == round &&
          other.reason == reason &&
          other.outOf == outOf &&
          other.kept == kept &&
          other.score == score &&
          other.isAbsent == isAbsent &&
          other.mark == mark &&
          other.status == status &&
          other.returnNote == returnNote &&
          other.published == published &&
          other.mine == mine;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (retakeId.hashCode) +
      (studentId.hashCode) +
      (student.hashCode) +
      (studentNumber.hashCode) +
      (sectionId.hashCode) +
      (sectionCode.hashCode) +
      (grade.hashCode) +
      (subject.hashCode) +
      (termCode.hashCode) +
      (round.hashCode) +
      (reason.hashCode) +
      (outOf.hashCode) +
      (kept.hashCode) +
      (score == null ? 0 : score!.hashCode) +
      (isAbsent.hashCode) +
      (mark == null ? 0 : mark!.hashCode) +
      (status.hashCode) +
      (returnNote == null ? 0 : returnNote!.hashCode) +
      (published.hashCode) +
      (mine.hashCode);

  @override
  String toString() =>
      'RetakeItem[retakeId=$retakeId, studentId=$studentId, student=$student, studentNumber=$studentNumber, sectionId=$sectionId, sectionCode=$sectionCode, grade=$grade, subject=$subject, termCode=$termCode, round=$round, reason=$reason, outOf=$outOf, kept=$kept, score=$score, isAbsent=$isAbsent, mark=$mark, status=$status, returnNote=$returnNote, published=$published, mine=$mine]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'retake_id'] = this.retakeId;
    json[r'student_id'] = this.studentId;
    json[r'student'] = this.student;
    json[r'student_number'] = this.studentNumber;
    json[r'section_id'] = this.sectionId;
    json[r'section_code'] = this.sectionCode;
    json[r'grade'] = this.grade;
    json[r'subject'] = this.subject;
    json[r'term_code'] = this.termCode;
    json[r'round'] = this.round;
    json[r'reason'] = this.reason;
    json[r'out_of'] = this.outOf;
    json[r'kept'] = this.kept;
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    json[r'is_absent'] = this.isAbsent;
    if (this.mark != null) {
      json[r'mark'] = this.mark;
    } else {
      json[r'mark'] = null;
    }
    json[r'status'] = this.status;
    if (this.returnNote != null) {
      json[r'return_note'] = this.returnNote;
    } else {
      json[r'return_note'] = null;
    }
    json[r'published'] = this.published;
    json[r'mine'] = this.mine;
    return json;
  }

  /// Returns a new [RetakeItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static RetakeItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'retake_id'),
            'Required key "RetakeItem[retake_id]" is missing from JSON.');
        assert(json[r'retake_id'] != null,
            'Required key "RetakeItem[retake_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "RetakeItem[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "RetakeItem[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "RetakeItem[student]" is missing from JSON.');
        assert(json[r'student'] != null,
            'Required key "RetakeItem[student]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "RetakeItem[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "RetakeItem[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'section_id'),
            'Required key "RetakeItem[section_id]" is missing from JSON.');
        assert(json[r'section_id'] != null,
            'Required key "RetakeItem[section_id]" has a null value in JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "RetakeItem[section_code]" is missing from JSON.');
        assert(json[r'section_code'] != null,
            'Required key "RetakeItem[section_code]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "RetakeItem[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "RetakeItem[grade]" has a null value in JSON.');
        assert(json.containsKey(r'subject'),
            'Required key "RetakeItem[subject]" is missing from JSON.');
        assert(json[r'subject'] != null,
            'Required key "RetakeItem[subject]" has a null value in JSON.');
        assert(json.containsKey(r'term_code'),
            'Required key "RetakeItem[term_code]" is missing from JSON.');
        assert(json[r'term_code'] != null,
            'Required key "RetakeItem[term_code]" has a null value in JSON.');
        assert(json.containsKey(r'round'),
            'Required key "RetakeItem[round]" is missing from JSON.');
        assert(json[r'round'] != null,
            'Required key "RetakeItem[round]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "RetakeItem[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "RetakeItem[reason]" has a null value in JSON.');
        assert(json.containsKey(r'out_of'),
            'Required key "RetakeItem[out_of]" is missing from JSON.');
        assert(json[r'out_of'] != null,
            'Required key "RetakeItem[out_of]" has a null value in JSON.');
        assert(json.containsKey(r'kept'),
            'Required key "RetakeItem[kept]" is missing from JSON.');
        assert(json[r'kept'] != null,
            'Required key "RetakeItem[kept]" has a null value in JSON.');
        assert(json.containsKey(r'score'),
            'Required key "RetakeItem[score]" is missing from JSON.');
        assert(json.containsKey(r'is_absent'),
            'Required key "RetakeItem[is_absent]" is missing from JSON.');
        assert(json[r'is_absent'] != null,
            'Required key "RetakeItem[is_absent]" has a null value in JSON.');
        assert(json.containsKey(r'mark'),
            'Required key "RetakeItem[mark]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "RetakeItem[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "RetakeItem[status]" has a null value in JSON.');
        assert(json.containsKey(r'return_note'),
            'Required key "RetakeItem[return_note]" is missing from JSON.');
        assert(json.containsKey(r'published'),
            'Required key "RetakeItem[published]" is missing from JSON.');
        assert(json[r'published'] != null,
            'Required key "RetakeItem[published]" has a null value in JSON.');
        assert(json.containsKey(r'mine'),
            'Required key "RetakeItem[mine]" is missing from JSON.');
        assert(json[r'mine'] != null,
            'Required key "RetakeItem[mine]" has a null value in JSON.');
        return true;
      }());

      return RetakeItem(
        retakeId: mapValueOfType<String>(json, r'retake_id')!,
        studentId: mapValueOfType<String>(json, r'student_id')!,
        student: LocalizedText.fromJson(json[r'student'])!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        sectionId: mapValueOfType<String>(json, r'section_id')!,
        sectionCode: mapValueOfType<String>(json, r'section_code')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        subject: LocalizedText.fromJson(json[r'subject'])!,
        termCode: mapValueOfType<String>(json, r'term_code')!,
        round: mapValueOfType<String>(json, r'round')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        outOf: mapValueOfType<int>(json, r'out_of')!,
        kept: mapValueOfType<double>(json, r'kept')!,
        score: mapValueOfType<double>(json, r'score'),
        isAbsent: mapValueOfType<bool>(json, r'is_absent')!,
        mark: mapValueOfType<int>(json, r'mark'),
        status: mapValueOfType<String>(json, r'status')!,
        returnNote: mapValueOfType<String>(json, r'return_note'),
        published: mapValueOfType<bool>(json, r'published')!,
        mine: mapValueOfType<bool>(json, r'mine')!,
      );
    }
    return null;
  }

  static List<RetakeItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <RetakeItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = RetakeItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, RetakeItem> mapFromJson(dynamic json) {
    final map = <String, RetakeItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = RetakeItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of RetakeItem-objects as value to a dart map
  static Map<String, List<RetakeItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<RetakeItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = RetakeItem.listFromJson(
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
    'student_id',
    'student',
    'student_number',
    'section_id',
    'section_code',
    'grade',
    'subject',
    'term_code',
    'round',
    'reason',
    'out_of',
    'kept',
    'score',
    'is_absent',
    'mark',
    'status',
    'return_note',
    'published',
    'mine',
  };
}
