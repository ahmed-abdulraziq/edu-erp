//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionSetupUpdate {
  /// Returns a new [AdmissionSetupUpdate] instance.
  AdmissionSetupUpdate({
    required this.slug,
    required this.intro,
    required this.retentionDays,
    required this.confirmDays,
    required this.academicYearId,
    required this.opensOn,
    required this.closesOn,
    this.grades = const [],
    this.documents = const [],
  });

  String? slug;

  LocalizedText? intro;

  int retentionDays;

  int confirmDays;

  String academicYearId;

  DateTime? opensOn;

  DateTime? closesOn;

  List<GradeSeats>? grades;

  List<DocumentSetup>? documents;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdmissionSetupUpdate &&
          other.slug == slug &&
          other.intro == intro &&
          other.retentionDays == retentionDays &&
          other.confirmDays == confirmDays &&
          other.academicYearId == academicYearId &&
          other.opensOn == opensOn &&
          other.closesOn == closesOn &&
          _deepEquality.equals(other.grades, grades) &&
          _deepEquality.equals(other.documents, documents);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (slug == null ? 0 : slug!.hashCode) +
      (intro == null ? 0 : intro!.hashCode) +
      (retentionDays.hashCode) +
      (confirmDays.hashCode) +
      (academicYearId.hashCode) +
      (opensOn == null ? 0 : opensOn!.hashCode) +
      (closesOn == null ? 0 : closesOn!.hashCode) +
      (grades == null ? 0 : grades!.hashCode) +
      (documents == null ? 0 : documents!.hashCode);

  @override
  String toString() =>
      'AdmissionSetupUpdate[slug=$slug, intro=$intro, retentionDays=$retentionDays, confirmDays=$confirmDays, academicYearId=$academicYearId, opensOn=$opensOn, closesOn=$closesOn, grades=$grades, documents=$documents]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.slug != null) {
      json[r'slug'] = this.slug;
    } else {
      json[r'slug'] = null;
    }
    if (this.intro != null) {
      json[r'intro'] = this.intro;
    } else {
      json[r'intro'] = null;
    }
    json[r'retention_days'] = this.retentionDays;
    json[r'confirm_days'] = this.confirmDays;
    json[r'academic_year_id'] = this.academicYearId;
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
    if (this.grades != null) {
      json[r'grades'] = this.grades;
    } else {
      json[r'grades'] = null;
    }
    if (this.documents != null) {
      json[r'documents'] = this.documents;
    } else {
      json[r'documents'] = null;
    }
    return json;
  }

  /// Returns a new [AdmissionSetupUpdate] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionSetupUpdate? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'slug'),
            'Required key "AdmissionSetupUpdate[slug]" is missing from JSON.');
        assert(json.containsKey(r'intro'),
            'Required key "AdmissionSetupUpdate[intro]" is missing from JSON.');
        assert(json.containsKey(r'retention_days'),
            'Required key "AdmissionSetupUpdate[retention_days]" is missing from JSON.');
        assert(json[r'retention_days'] != null,
            'Required key "AdmissionSetupUpdate[retention_days]" has a null value in JSON.');
        assert(json.containsKey(r'confirm_days'),
            'Required key "AdmissionSetupUpdate[confirm_days]" is missing from JSON.');
        assert(json[r'confirm_days'] != null,
            'Required key "AdmissionSetupUpdate[confirm_days]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year_id'),
            'Required key "AdmissionSetupUpdate[academic_year_id]" is missing from JSON.');
        assert(json[r'academic_year_id'] != null,
            'Required key "AdmissionSetupUpdate[academic_year_id]" has a null value in JSON.');
        assert(json.containsKey(r'opens_on'),
            'Required key "AdmissionSetupUpdate[opens_on]" is missing from JSON.');
        assert(json.containsKey(r'closes_on'),
            'Required key "AdmissionSetupUpdate[closes_on]" is missing from JSON.');
        assert(json.containsKey(r'grades'),
            'Required key "AdmissionSetupUpdate[grades]" is missing from JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "AdmissionSetupUpdate[documents]" is missing from JSON.');
        return true;
      }());

      return AdmissionSetupUpdate(
        slug: mapValueOfType<String>(json, r'slug'),
        intro: LocalizedText.fromJson(json[r'intro']),
        retentionDays: mapValueOfType<int>(json, r'retention_days')!,
        confirmDays: mapValueOfType<int>(json, r'confirm_days')!,
        academicYearId: mapValueOfType<String>(json, r'academic_year_id')!,
        opensOn: mapDateTime(json, r'opens_on', r''),
        closesOn: mapDateTime(json, r'closes_on', r''),
        grades: GradeSeats.listFromJson(json[r'grades']),
        documents: DocumentSetup.listFromJson(json[r'documents']),
      );
    }
    return null;
  }

  static List<AdmissionSetupUpdate> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AdmissionSetupUpdate>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionSetupUpdate.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionSetupUpdate> mapFromJson(dynamic json) {
    final map = <String, AdmissionSetupUpdate>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionSetupUpdate.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionSetupUpdate-objects as value to a dart map
  static Map<String, List<AdmissionSetupUpdate>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AdmissionSetupUpdate>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionSetupUpdate.listFromJson(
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
    'intro',
    'retention_days',
    'confirm_days',
    'academic_year_id',
    'opens_on',
    'closes_on',
    'grades',
    'documents',
  };
}
