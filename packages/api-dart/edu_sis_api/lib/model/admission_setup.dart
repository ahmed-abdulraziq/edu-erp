//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionSetup {
  /// Returns a new [AdmissionSetup] instance.
  AdmissionSetup({
    required this.slug,
    required this.pageBase,
    required this.intro,
    required this.retentionDays,
    required this.confirmDays,
    this.years = const [],
    required this.academicYearId,
    required this.opensOn,
    required this.closesOn,
    this.grades = const [],
    this.documents = const [],
    required this.byCampus,
    this.campuses = const [],
  });

  String? slug;

  String pageBase;

  LocalizedText intro;

  int retentionDays;

  int confirmDays;

  List<AdmissionYear> years;

  String? academicYearId;

  DateTime? opensOn;

  DateTime? closesOn;

  List<GradeSeats> grades;

  List<DocumentSetup> documents;

  bool byCampus;

  List<CampusRef> campuses;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdmissionSetup &&
          other.slug == slug &&
          other.pageBase == pageBase &&
          other.intro == intro &&
          other.retentionDays == retentionDays &&
          other.confirmDays == confirmDays &&
          _deepEquality.equals(other.years, years) &&
          other.academicYearId == academicYearId &&
          other.opensOn == opensOn &&
          other.closesOn == closesOn &&
          _deepEquality.equals(other.grades, grades) &&
          _deepEquality.equals(other.documents, documents) &&
          other.byCampus == byCampus &&
          _deepEquality.equals(other.campuses, campuses);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (slug == null ? 0 : slug!.hashCode) +
      (pageBase.hashCode) +
      (intro.hashCode) +
      (retentionDays.hashCode) +
      (confirmDays.hashCode) +
      (years.hashCode) +
      (academicYearId == null ? 0 : academicYearId!.hashCode) +
      (opensOn == null ? 0 : opensOn!.hashCode) +
      (closesOn == null ? 0 : closesOn!.hashCode) +
      (grades.hashCode) +
      (documents.hashCode) +
      (byCampus.hashCode) +
      (campuses.hashCode);

  @override
  String toString() =>
      'AdmissionSetup[slug=$slug, pageBase=$pageBase, intro=$intro, retentionDays=$retentionDays, confirmDays=$confirmDays, years=$years, academicYearId=$academicYearId, opensOn=$opensOn, closesOn=$closesOn, grades=$grades, documents=$documents, byCampus=$byCampus, campuses=$campuses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.slug != null) {
      json[r'slug'] = this.slug;
    } else {
      json[r'slug'] = null;
    }
    json[r'page_base'] = this.pageBase;
    json[r'intro'] = this.intro;
    json[r'retention_days'] = this.retentionDays;
    json[r'confirm_days'] = this.confirmDays;
    json[r'years'] = this.years;
    if (this.academicYearId != null) {
      json[r'academic_year_id'] = this.academicYearId;
    } else {
      json[r'academic_year_id'] = null;
    }
    if (this.opensOn != null) {
      json[r'opens_on'] = _dateFormatter.format(this.opensOn!);
    } else {
      json[r'opens_on'] = null;
    }
    if (this.closesOn != null) {
      json[r'closes_on'] = _dateFormatter.format(this.closesOn!);
    } else {
      json[r'closes_on'] = null;
    }
    json[r'grades'] = this.grades;
    json[r'documents'] = this.documents;
    json[r'by_campus'] = this.byCampus;
    json[r'campuses'] = this.campuses;
    return json;
  }

  /// Returns a new [AdmissionSetup] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionSetup? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'slug'),
            'Required key "AdmissionSetup[slug]" is missing from JSON.');
        assert(json.containsKey(r'page_base'),
            'Required key "AdmissionSetup[page_base]" is missing from JSON.');
        assert(json[r'page_base'] != null,
            'Required key "AdmissionSetup[page_base]" has a null value in JSON.');
        assert(json.containsKey(r'intro'),
            'Required key "AdmissionSetup[intro]" is missing from JSON.');
        assert(json[r'intro'] != null,
            'Required key "AdmissionSetup[intro]" has a null value in JSON.');
        assert(json.containsKey(r'retention_days'),
            'Required key "AdmissionSetup[retention_days]" is missing from JSON.');
        assert(json[r'retention_days'] != null,
            'Required key "AdmissionSetup[retention_days]" has a null value in JSON.');
        assert(json.containsKey(r'confirm_days'),
            'Required key "AdmissionSetup[confirm_days]" is missing from JSON.');
        assert(json[r'confirm_days'] != null,
            'Required key "AdmissionSetup[confirm_days]" has a null value in JSON.');
        assert(json.containsKey(r'years'),
            'Required key "AdmissionSetup[years]" is missing from JSON.');
        assert(json[r'years'] != null,
            'Required key "AdmissionSetup[years]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year_id'),
            'Required key "AdmissionSetup[academic_year_id]" is missing from JSON.');
        assert(json.containsKey(r'opens_on'),
            'Required key "AdmissionSetup[opens_on]" is missing from JSON.');
        assert(json.containsKey(r'closes_on'),
            'Required key "AdmissionSetup[closes_on]" is missing from JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "AdmissionSetup[grades]" is missing from JSON.');
        assert(json[r'grades'] != null,
            'Required key "AdmissionSetup[grades]" has a null value in JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "AdmissionSetup[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "AdmissionSetup[documents]" has a null value in JSON.');
        assert(json.containsKey(r'by_campus'),
            'Required key "AdmissionSetup[by_campus]" is missing from JSON.');
        assert(json[r'by_campus'] != null,
            'Required key "AdmissionSetup[by_campus]" has a null value in JSON.');
        assert(json.containsKey(r'campuses'),
            'Required key "AdmissionSetup[campuses]" is missing from JSON.');
        assert(json[r'campuses'] != null,
            'Required key "AdmissionSetup[campuses]" has a null value in JSON.');
        return true;
      }());

      return AdmissionSetup(
        slug: mapValueOfType<String>(json, r'slug'),
        pageBase: mapValueOfType<String>(json, r'page_base')!,
        intro: LocalizedText.fromJson(json[r'intro'])!,
        retentionDays: mapValueOfType<int>(json, r'retention_days')!,
        confirmDays: mapValueOfType<int>(json, r'confirm_days')!,
        years: AdmissionYear.listFromJson(json[r'years']),
        academicYearId: mapValueOfType<String>(json, r'academic_year_id'),
        opensOn: mapDateTime(json, r'opens_on', r''),
        closesOn: mapDateTime(json, r'closes_on', r''),
        grades: GradeSeats.listFromJson(json[r'grades']),
        documents: DocumentSetup.listFromJson(json[r'documents']),
        byCampus: mapValueOfType<bool>(json, r'by_campus')!,
        campuses: CampusRef.listFromJson(json[r'campuses']),
      );
    }
    return null;
  }

  static List<AdmissionSetup> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AdmissionSetup>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionSetup.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionSetup> mapFromJson(dynamic json) {
    final map = <String, AdmissionSetup>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionSetup.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionSetup-objects as value to a dart map
  static Map<String, List<AdmissionSetup>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AdmissionSetup>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionSetup.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'slug',
    'page_base',
    'intro',
    'retention_days',
    'confirm_days',
    'years',
    'academic_year_id',
    'opens_on',
    'closes_on',
    'grades',
    'documents',
    'by_campus',
    'campuses',
  };
}
