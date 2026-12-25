//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplyPageInfo {
  /// Returns a new [ApplyPageInfo] instance.
  ApplyPageInfo({
    required this.school,
    required this.logo,
    required this.intro,
    required this.retentionDays,
    this.rounds = const [],
    this.documents = const [],
    required this.trial,
  });

  LocalizedText school;

  FileLink? logo;

  LocalizedText intro;

  int retentionDays;

  List<OpenRound> rounds;

  List<RequiredDocument> documents;

  bool trial;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplyPageInfo &&
          other.school == school &&
          other.logo == logo &&
          other.intro == intro &&
          other.retentionDays == retentionDays &&
          _deepEquality.equals(other.rounds, rounds) &&
          _deepEquality.equals(other.documents, documents) &&
          other.trial == trial;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (school.hashCode) +
      (logo == null ? 0 : logo!.hashCode) +
      (intro.hashCode) +
      (retentionDays.hashCode) +
      (rounds.hashCode) +
      (documents.hashCode) +
      (trial.hashCode);

  @override
  String toString() =>
      'ApplyPageInfo[school=$school, logo=$logo, intro=$intro, retentionDays=$retentionDays, rounds=$rounds, documents=$documents, trial=$trial]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school'] = this.school;
    if (this.logo != null) {
      json[r'logo'] = this.logo;
    } else {
      json[r'logo'] = null;
    }
    json[r'intro'] = this.intro;
    json[r'retention_days'] = this.retentionDays;
    json[r'rounds'] = this.rounds;
    json[r'documents'] = this.documents;
    json[r'trial'] = this.trial;
    return json;
  }

  /// Returns a new [ApplyPageInfo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplyPageInfo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school'),
            'Required key "ApplyPageInfo[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "ApplyPageInfo[school]" has a null value in JSON.');
        assert(json.containsKey(r'logo'),
            'Required key "ApplyPageInfo[logo]" is missing from JSON.');
        assert(json.containsKey(r'intro'),
            'Required key "ApplyPageInfo[intro]" is missing from JSON.');
        assert(json[r'intro'] != null,
            'Required key "ApplyPageInfo[intro]" has a null value in JSON.');
        assert(json.containsKey(r'retention_days'),
            'Required key "ApplyPageInfo[retention_days]" is missing from JSON.');
        assert(json[r'retention_days'] != null,
            'Required key "ApplyPageInfo[retention_days]" has a null value in JSON.');
        assert(json.containsKey(r'rounds'),
            'Required key "ApplyPageInfo[rounds]" is missing from JSON.');
        assert(json[r'rounds'] != null,
            'Required key "ApplyPageInfo[rounds]" has a null value in JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "ApplyPageInfo[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "ApplyPageInfo[documents]" has a null value in JSON.');
        assert(json.containsKey(r'trial'),
            'Required key "ApplyPageInfo[trial]" is missing from JSON.');
        assert(json[r'trial'] != null,
            'Required key "ApplyPageInfo[trial]" has a null value in JSON.');
        return true;
      }());

      return ApplyPageInfo(
        school: LocalizedText.fromJson(json[r'school'])!,
        logo: FileLink.fromJson(json[r'logo']),
        intro: LocalizedText.fromJson(json[r'intro'])!,
        retentionDays: mapValueOfType<int>(json, r'retention_days')!,
        rounds: OpenRound.listFromJson(json[r'rounds']),
        documents: RequiredDocument.listFromJson(json[r'documents']),
        trial: mapValueOfType<bool>(json, r'trial')!,
      );
    }
    return null;
  }

  static List<ApplyPageInfo> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplyPageInfo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplyPageInfo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplyPageInfo> mapFromJson(dynamic json) {
    final map = <String, ApplyPageInfo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplyPageInfo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplyPageInfo-objects as value to a dart map
  static Map<String, List<ApplyPageInfo>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplyPageInfo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplyPageInfo.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school',
    'logo',
    'intro',
    'retention_days',
    'rounds',
    'documents',
    'trial',
  };
}
