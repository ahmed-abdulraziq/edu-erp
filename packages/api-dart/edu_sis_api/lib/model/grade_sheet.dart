//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GradeSheet {
  /// Returns a new [GradeSheet] instance.
  GradeSheet({
    required this.sectionId,
    required this.sectionCode,
    required this.gender,
    required this.grade,
    required this.term,
    required this.planId,
    required this.subjectId,
    required this.subject,
    required this.model,
    required this.part_,
    required this.status,
    required this.version,
    required this.savedAt,
    required this.submittedAt,
    required this.submittedBy,
    required this.returnNote,
    required this.returnedBy,
    required this.approvedAt,
    required this.approvedBy,
    required this.published,
    required this.canEdit,
    required this.canReview,
    required this.passMark,
    required this.finalMin,
    this.items = const [],
    this.students = const [],
    required this.distribution,
  });

  String sectionId;

  String sectionCode;

  String gender;

  LocalizedText grade;

  TermRef term;

  String planId;

  String subjectId;

  LocalizedText subject;

  String model;

  String part_;

  String status;

  int version;

  DateTime? savedAt;

  DateTime? submittedAt;

  LocalizedText? submittedBy;

  String? returnNote;

  LocalizedText? returnedBy;

  DateTime? approvedAt;

  LocalizedText? approvedBy;

  bool published;

  bool canEdit;

  bool canReview;

  int passMark;

  int? finalMin;

  List<SheetItem> items;

  List<SheetRow> students;

  Distribution? distribution;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GradeSheet &&
          other.sectionId == sectionId &&
          other.sectionCode == sectionCode &&
          other.gender == gender &&
          other.grade == grade &&
          other.term == term &&
          other.planId == planId &&
          other.subjectId == subjectId &&
          other.subject == subject &&
          other.model == model &&
          other.part_ == part_ &&
          other.status == status &&
          other.version == version &&
          other.savedAt == savedAt &&
          other.submittedAt == submittedAt &&
          other.submittedBy == submittedBy &&
          other.returnNote == returnNote &&
          other.returnedBy == returnedBy &&
          other.approvedAt == approvedAt &&
          other.approvedBy == approvedBy &&
          other.published == published &&
          other.canEdit == canEdit &&
          other.canReview == canReview &&
          other.passMark == passMark &&
          other.finalMin == finalMin &&
          _deepEquality.equals(other.items, items) &&
          _deepEquality.equals(other.students, students) &&
          other.distribution == distribution;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (sectionId.hashCode) +
      (sectionCode.hashCode) +
      (gender.hashCode) +
      (grade.hashCode) +
      (term.hashCode) +
      (planId.hashCode) +
      (subjectId.hashCode) +
      (subject.hashCode) +
      (model.hashCode) +
      (part_.hashCode) +
      (status.hashCode) +
      (version.hashCode) +
      (savedAt == null ? 0 : savedAt!.hashCode) +
      (submittedAt == null ? 0 : submittedAt!.hashCode) +
      (submittedBy == null ? 0 : submittedBy!.hashCode) +
      (returnNote == null ? 0 : returnNote!.hashCode) +
      (returnedBy == null ? 0 : returnedBy!.hashCode) +
      (approvedAt == null ? 0 : approvedAt!.hashCode) +
      (approvedBy == null ? 0 : approvedBy!.hashCode) +
      (published.hashCode) +
      (canEdit.hashCode) +
      (canReview.hashCode) +
      (passMark.hashCode) +
      (finalMin == null ? 0 : finalMin!.hashCode) +
      (items.hashCode) +
      (students.hashCode) +
      (distribution == null ? 0 : distribution!.hashCode);

  @override
  String toString() =>
      'GradeSheet[sectionId=$sectionId, sectionCode=$sectionCode, gender=$gender, grade=$grade, term=$term, planId=$planId, subjectId=$subjectId, subject=$subject, model=$model, part_=$part_, status=$status, version=$version, savedAt=$savedAt, submittedAt=$submittedAt, submittedBy=$submittedBy, returnNote=$returnNote, returnedBy=$returnedBy, approvedAt=$approvedAt, approvedBy=$approvedBy, published=$published, canEdit=$canEdit, canReview=$canReview, passMark=$passMark, finalMin=$finalMin, items=$items, students=$students, distribution=$distribution]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'section_id'] = this.sectionId;
    json[r'section_code'] = this.sectionCode;
    json[r'gender'] = this.gender;
    json[r'grade'] = this.grade;
    json[r'term'] = this.term;
    json[r'plan_id'] = this.planId;
    json[r'subject_id'] = this.subjectId;
    json[r'subject'] = this.subject;
    json[r'model'] = this.model;
    json[r'part'] = this.part_;
    json[r'status'] = this.status;
    json[r'version'] = this.version;
    if (this.savedAt != null) {
      json[r'saved_at'] = this.savedAt!.toUtc().toIso8601String();
    } else {
      json[r'saved_at'] = null;
    }
    if (this.submittedAt != null) {
      json[r'submitted_at'] = this.submittedAt!.toUtc().toIso8601String();
    } else {
      json[r'submitted_at'] = null;
    }
    if (this.submittedBy != null) {
      json[r'submitted_by'] = this.submittedBy;
    } else {
      json[r'submitted_by'] = null;
    }
    if (this.returnNote != null) {
      json[r'return_note'] = this.returnNote;
    } else {
      json[r'return_note'] = null;
    }
    if (this.returnedBy != null) {
      json[r'returned_by'] = this.returnedBy;
    } else {
      json[r'returned_by'] = null;
    }
    if (this.approvedAt != null) {
      json[r'approved_at'] = this.approvedAt!.toUtc().toIso8601String();
    } else {
      json[r'approved_at'] = null;
    }
    if (this.approvedBy != null) {
      json[r'approved_by'] = this.approvedBy;
    } else {
      json[r'approved_by'] = null;
    }
    json[r'published'] = this.published;
    json[r'can_edit'] = this.canEdit;
    json[r'can_review'] = this.canReview;
    json[r'pass_mark'] = this.passMark;
    if (this.finalMin != null) {
      json[r'final_min'] = this.finalMin;
    } else {
      json[r'final_min'] = null;
    }
    json[r'items'] = this.items;
    json[r'students'] = this.students;
    if (this.distribution != null) {
      json[r'distribution'] = this.distribution;
    } else {
      json[r'distribution'] = null;
    }
    return json;
  }

  /// Returns a new [GradeSheet] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GradeSheet? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'section_id'),
            'Required key "GradeSheet[section_id]" is missing from JSON.');
        assert(json[r'section_id'] != null,
            'Required key "GradeSheet[section_id]" has a null value in JSON.');
        assert(json.containsKey(r'section_code'),
            'Required key "GradeSheet[section_code]" is missing from JSON.');
        assert(json[r'section_code'] != null,
            'Required key "GradeSheet[section_code]" has a null value in JSON.');
        assert(json.containsKey(r'gender'),
            'Required key "GradeSheet[gender]" is missing from JSON.');
        assert(json[r'gender'] != null,
            'Required key "GradeSheet[gender]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "GradeSheet[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "GradeSheet[grade]" has a null value in JSON.');
        assert(json.containsKey(r'term'),
            'Required key "GradeSheet[term]" is missing from JSON.');
        assert(json[r'term'] != null,
            'Required key "GradeSheet[term]" has a null value in JSON.');
        assert(json.containsKey(r'plan_id'),
            'Required key "GradeSheet[plan_id]" is missing from JSON.');
        assert(json[r'plan_id'] != null,
            'Required key "GradeSheet[plan_id]" has a null value in JSON.');
        assert(json.containsKey(r'subject_id'),
            'Required key "GradeSheet[subject_id]" is missing from JSON.');
        assert(json[r'subject_id'] != null,
            'Required key "GradeSheet[subject_id]" has a null value in JSON.');
        assert(json.containsKey(r'subject'),
            'Required key "GradeSheet[subject]" is missing from JSON.');
        assert(json[r'subject'] != null,
            'Required key "GradeSheet[subject]" has a null value in JSON.');
        assert(json.containsKey(r'model'),
            'Required key "GradeSheet[model]" is missing from JSON.');
        assert(json[r'model'] != null,
            'Required key "GradeSheet[model]" has a null value in JSON.');
        assert(json.containsKey(r'part'),
            'Required key "GradeSheet[part]" is missing from JSON.');
        assert(json[r'part'] != null,
            'Required key "GradeSheet[part]" has a null value in JSON.');
        assert(json.containsKey(r'status'),
            'Required key "GradeSheet[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "GradeSheet[status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "GradeSheet[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "GradeSheet[version]" has a null value in JSON.');
        assert(json.containsKey(r'saved_at'),
            'Required key "GradeSheet[saved_at]" is missing from JSON.');
        assert(json.containsKey(r'submitted_at'),
            'Required key "GradeSheet[submitted_at]" is missing from JSON.');
        assert(json.containsKey(r'submitted_by'),
            'Required key "GradeSheet[submitted_by]" is missing from JSON.');
        assert(json.containsKey(r'return_note'),
            'Required key "GradeSheet[return_note]" is missing from JSON.');
        assert(json.containsKey(r'returned_by'),
            'Required key "GradeSheet[returned_by]" is missing from JSON.');
        assert(json.containsKey(r'approved_at'),
            'Required key "GradeSheet[approved_at]" is missing from JSON.');
        assert(json.containsKey(r'approved_by'),
            'Required key "GradeSheet[approved_by]" is missing from JSON.');
        assert(json.containsKey(r'published'),
            'Required key "GradeSheet[published]" is missing from JSON.');
        assert(json[r'published'] != null,
            'Required key "GradeSheet[published]" has a null value in JSON.');
        assert(json.containsKey(r'can_edit'),
            'Required key "GradeSheet[can_edit]" is missing from JSON.');
        assert(json[r'can_edit'] != null,
            'Required key "GradeSheet[can_edit]" has a null value in JSON.');
        assert(json.containsKey(r'can_review'),
            'Required key "GradeSheet[can_review]" is missing from JSON.');
        assert(json[r'can_review'] != null,
            'Required key "GradeSheet[can_review]" has a null value in JSON.');
        assert(json.containsKey(r'pass_mark'),
            'Required key "GradeSheet[pass_mark]" is missing from JSON.');
        assert(json[r'pass_mark'] != null,
            'Required key "GradeSheet[pass_mark]" has a null value in JSON.');
        assert(json.containsKey(r'final_min'),
            'Required key "GradeSheet[final_min]" is missing from JSON.');
        assert(json.containsKey(r'items'),
            'Required key "GradeSheet[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "GradeSheet[items]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "GradeSheet[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "GradeSheet[students]" has a null value in JSON.');
        assert(json.containsKey(r'distribution'),
            'Required key "GradeSheet[distribution]" is missing from JSON.');
        return true;
      }());

      return GradeSheet(
        sectionId: mapValueOfType<String>(json, r'section_id')!,
        sectionCode: mapValueOfType<String>(json, r'section_code')!,
        gender: mapValueOfType<String>(json, r'gender')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        term: TermRef.fromJson(json[r'term'])!,
        planId: mapValueOfType<String>(json, r'plan_id')!,
        subjectId: mapValueOfType<String>(json, r'subject_id')!,
        subject: LocalizedText.fromJson(json[r'subject'])!,
        model: mapValueOfType<String>(json, r'model')!,
        part_: mapValueOfType<String>(json, r'part')!,
        status: mapValueOfType<String>(json, r'status')!,
        version: mapValueOfType<int>(json, r'version')!,
        savedAt: mapDateTime(json, r'saved_at', r''),
        submittedAt: mapDateTime(json, r'submitted_at', r''),
        submittedBy: LocalizedText.fromJson(json[r'submitted_by']),
        returnNote: mapValueOfType<String>(json, r'return_note'),
        returnedBy: LocalizedText.fromJson(json[r'returned_by']),
        approvedAt: mapDateTime(json, r'approved_at', r''),
        approvedBy: LocalizedText.fromJson(json[r'approved_by']),
        published: mapValueOfType<bool>(json, r'published')!,
        canEdit: mapValueOfType<bool>(json, r'can_edit')!,
        canReview: mapValueOfType<bool>(json, r'can_review')!,
        passMark: mapValueOfType<int>(json, r'pass_mark')!,
        finalMin: mapValueOfType<int>(json, r'final_min'),
        items: SheetItem.listFromJson(json[r'items']),
        students: SheetRow.listFromJson(json[r'students']),
        distribution: Distribution.fromJson(json[r'distribution']),
      );
    }
    return null;
  }

  static List<GradeSheet> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GradeSheet>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GradeSheet.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GradeSheet> mapFromJson(dynamic json) {
    final map = <String, GradeSheet>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GradeSheet.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GradeSheet-objects as value to a dart map
  static Map<String, List<GradeSheet>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GradeSheet>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GradeSheet.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'section_id',
    'section_code',
    'gender',
    'grade',
    'term',
    'plan_id',
    'subject_id',
    'subject',
    'model',
    'part',
    'status',
    'version',
    'saved_at',
    'submitted_at',
    'submitted_by',
    'return_note',
    'returned_by',
    'approved_at',
    'approved_by',
    'published',
    'can_edit',
    'can_review',
    'pass_mark',
    'final_min',
    'items',
    'students',
    'distribution',
  };
}
