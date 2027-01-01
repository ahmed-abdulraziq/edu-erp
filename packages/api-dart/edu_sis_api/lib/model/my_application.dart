//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyApplication {
  /// Returns a new [MyApplication] instance.
  MyApplication({
    required this.id,
    required this.number,
    required this.status,
    required this.version,
    required this.editable,
    required this.academicYearId,
    required this.academicYear,
    required this.gradeId,
    required this.grade,
    required this.data,
    required this.phone,
    this.files = const [],
    this.documents = const [],
    required this.meeting,
    this.steps = const [],
    required this.confirmBy,
    required this.confirmed,
    required this.fees,
    required this.campus,
  });

  String id;

  String? number;

  String status;

  int version;

  bool editable;

  String academicYearId;

  String academicYear;

  String gradeId;

  LocalizedText grade;

  ApplicationInput data;

  String phone;

  List<ApplicationFile> files;

  List<RequiredDocument> documents;

  MyMeeting? meeting;

  List<MyStep> steps;

  DateTime? confirmBy;

  bool confirmed;

  FeeQuote? fees;

  CampusRef? campus;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyApplication &&
          other.id == id &&
          other.number == number &&
          other.status == status &&
          other.version == version &&
          other.editable == editable &&
          other.academicYearId == academicYearId &&
          other.academicYear == academicYear &&
          other.gradeId == gradeId &&
          other.grade == grade &&
          other.data == data &&
          other.phone == phone &&
          _deepEquality.equals(other.files, files) &&
          _deepEquality.equals(other.documents, documents) &&
          other.meeting == meeting &&
          _deepEquality.equals(other.steps, steps) &&
          other.confirmBy == confirmBy &&
          other.confirmed == confirmed &&
          other.fees == fees &&
          other.campus == campus;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number == null ? 0 : number!.hashCode) +
      (status.hashCode) +
      (version.hashCode) +
      (editable.hashCode) +
      (academicYearId.hashCode) +
      (academicYear.hashCode) +
      (gradeId.hashCode) +
      (grade.hashCode) +
      (data.hashCode) +
      (phone.hashCode) +
      (files.hashCode) +
      (documents.hashCode) +
      (meeting == null ? 0 : meeting!.hashCode) +
      (steps.hashCode) +
      (confirmBy == null ? 0 : confirmBy!.hashCode) +
      (confirmed.hashCode) +
      (fees == null ? 0 : fees!.hashCode) +
      (campus == null ? 0 : campus!.hashCode);

  @override
  String toString() =>
      'MyApplication[id=$id, number=$number, status=$status, version=$version, editable=$editable, academicYearId=$academicYearId, academicYear=$academicYear, gradeId=$gradeId, grade=$grade, data=$data, phone=$phone, files=$files, documents=$documents, meeting=$meeting, steps=$steps, confirmBy=$confirmBy, confirmed=$confirmed, fees=$fees, campus=$campus]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    if (this.number != null) {
      json[r'number'] = this.number;
    } else {
      json[r'number'] = null;
    }
    json[r'status'] = this.status;
    json[r'version'] = this.version;
    json[r'editable'] = this.editable;
    json[r'academic_year_id'] = this.academicYearId;
    json[r'academic_year'] = this.academicYear;
    json[r'grade_id'] = this.gradeId;
    json[r'grade'] = this.grade;
    json[r'data'] = this.data;
    json[r'phone'] = this.phone;
    json[r'files'] = this.files;
    json[r'documents'] = this.documents;
    if (this.meeting != null) {
      json[r'meeting'] = this.meeting;
    } else {
      json[r'meeting'] = null;
    }
    json[r'steps'] = this.steps;
    if (this.confirmBy != null) {
      json[r'confirm_by'] = _dateFormatter.format(this.confirmBy!);
    } else {
      json[r'confirm_by'] = null;
    }
    json[r'confirmed'] = this.confirmed;
    if (this.fees != null) {
      json[r'fees'] = this.fees;
    } else {
      json[r'fees'] = null;
    }
    if (this.campus != null) {
      json[r'campus'] = this.campus;
    } else {
      json[r'campus'] = null;
    }
    return json;
  }

  /// Returns a new [MyApplication] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyApplication? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "MyApplication[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "MyApplication[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "MyApplication[number]" is missing from JSON.');
        assert(json.containsKey(r'status'),
            'Required key "MyApplication[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "MyApplication[status]" has a null value in JSON.');
        assert(json.containsKey(r'version'),
            'Required key "MyApplication[version]" is missing from JSON.');
        assert(json[r'version'] != null,
            'Required key "MyApplication[version]" has a null value in JSON.');
        assert(json.containsKey(r'editable'),
            'Required key "MyApplication[editable]" is missing from JSON.');
        assert(json[r'editable'] != null,
            'Required key "MyApplication[editable]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year_id'),
            'Required key "MyApplication[academic_year_id]" is missing from JSON.');
        assert(json[r'academic_year_id'] != null,
            'Required key "MyApplication[academic_year_id]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year'),
            'Required key "MyApplication[academic_year]" is missing from JSON.');
        assert(json[r'academic_year'] != null,
            'Required key "MyApplication[academic_year]" has a null value in JSON.');
        assert(json.containsKey(r'grade_id'),
            'Required key "MyApplication[grade_id]" is missing from JSON.');
        assert(json[r'grade_id'] != null,
            'Required key "MyApplication[grade_id]" has a null value in JSON.');
        assert(json.containsKey(r'grade'),
            'Required key "MyApplication[grade]" is missing from JSON.');
        assert(json[r'grade'] != null,
            'Required key "MyApplication[grade]" has a null value in JSON.');
        assert(json.containsKey(r'data'),
            'Required key "MyApplication[data]" is missing from JSON.');
        assert(json[r'data'] != null,
            'Required key "MyApplication[data]" has a null value in JSON.');
        assert(json.containsKey(r'phone'),
            'Required key "MyApplication[phone]" is missing from JSON.');
        assert(json[r'phone'] != null,
            'Required key "MyApplication[phone]" has a null value in JSON.');
        assert(json.containsKey(r'files'),
            'Required key "MyApplication[files]" is missing from JSON.');
        assert(json[r'files'] != null,
            'Required key "MyApplication[files]" has a null value in JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "MyApplication[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "MyApplication[documents]" has a null value in JSON.');
        assert(json.containsKey(r'meeting'),
            'Required key "MyApplication[meeting]" is missing from JSON.');
        assert(json.containsKey(r'steps'),
            'Required key "MyApplication[steps]" is missing from JSON.');
        assert(json[r'steps'] != null,
            'Required key "MyApplication[steps]" has a null value in JSON.');
        assert(json.containsKey(r'confirm_by'),
            'Required key "MyApplication[confirm_by]" is missing from JSON.');
        assert(json.containsKey(r'confirmed'),
            'Required key "MyApplication[confirmed]" is missing from JSON.');
        assert(json[r'confirmed'] != null,
            'Required key "MyApplication[confirmed]" has a null value in JSON.');
        assert(json.containsKey(r'fees'),
            'Required key "MyApplication[fees]" is missing from JSON.');
        assert(json.containsKey(r'campus'),
            'Required key "MyApplication[campus]" is missing from JSON.');
        return true;
      }());

      return MyApplication(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number'),
        status: mapValueOfType<String>(json, r'status')!,
        version: mapValueOfType<int>(json, r'version')!,
        editable: mapValueOfType<bool>(json, r'editable')!,
        academicYearId: mapValueOfType<String>(json, r'academic_year_id')!,
        academicYear: mapValueOfType<String>(json, r'academic_year')!,
        gradeId: mapValueOfType<String>(json, r'grade_id')!,
        grade: LocalizedText.fromJson(json[r'grade'])!,
        data: ApplicationInput.fromJson(json[r'data'])!,
        phone: mapValueOfType<String>(json, r'phone')!,
        files: ApplicationFile.listFromJson(json[r'files']),
        documents: RequiredDocument.listFromJson(json[r'documents']),
        meeting: MyMeeting.fromJson(json[r'meeting']),
        steps: MyStep.listFromJson(json[r'steps']),
        confirmBy: mapDateTime(json, r'confirm_by', r''),
        confirmed: mapValueOfType<bool>(json, r'confirmed')!,
        fees: FeeQuote.fromJson(json[r'fees']),
        campus: CampusRef.fromJson(json[r'campus']),
      );
    }
    return null;
  }

  static List<MyApplication> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyApplication>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyApplication.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyApplication> mapFromJson(dynamic json) {
    final map = <String, MyApplication>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyApplication.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyApplication-objects as value to a dart map
  static Map<String, List<MyApplication>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyApplication>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyApplication.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'number',
    'status',
    'version',
    'editable',
    'academic_year_id',
    'academic_year',
    'grade_id',
    'grade',
    'data',
    'phone',
    'files',
    'documents',
    'meeting',
    'steps',
    'confirm_by',
    'confirmed',
    'fees',
    'campus',
  };
}
