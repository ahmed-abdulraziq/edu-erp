//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DocumentSettings {
  /// Returns a new [DocumentSettings] instance.
  DocumentSettings({
    required this.school,
    required this.logo,
    required this.signatoryName,
    required this.signatoryTitle,
    this.campuses = const [],
  });

  LocalizedText school;

  FileLink? logo;

  LocalizedText? signatoryName;

  LocalizedText? signatoryTitle;

  List<CampusSignatory> campuses;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentSettings &&
          other.school == school &&
          other.logo == logo &&
          other.signatoryName == signatoryName &&
          other.signatoryTitle == signatoryTitle &&
          _deepEquality.equals(other.campuses, campuses);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (school.hashCode) +
      (logo == null ? 0 : logo!.hashCode) +
      (signatoryName == null ? 0 : signatoryName!.hashCode) +
      (signatoryTitle == null ? 0 : signatoryTitle!.hashCode) +
      (campuses.hashCode);

  @override
  String toString() =>
      'DocumentSettings[school=$school, logo=$logo, signatoryName=$signatoryName, signatoryTitle=$signatoryTitle, campuses=$campuses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school'] = this.school;
    if (this.logo != null) {
      json[r'logo'] = this.logo;
    } else {
      json[r'logo'] = null;
    }
    if (this.signatoryName != null) {
      json[r'signatory_name'] = this.signatoryName;
    } else {
      json[r'signatory_name'] = null;
    }
    if (this.signatoryTitle != null) {
      json[r'signatory_title'] = this.signatoryTitle;
    } else {
      json[r'signatory_title'] = null;
    }
    json[r'campuses'] = this.campuses;
    return json;
  }

  /// Returns a new [DocumentSettings] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DocumentSettings? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school'),
            'Required key "DocumentSettings[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "DocumentSettings[school]" has a null value in JSON.');
        assert(json.containsKey(r'logo'),
            'Required key "DocumentSettings[logo]" is missing from JSON.');
        assert(json.containsKey(r'signatory_name'),
            'Required key "DocumentSettings[signatory_name]" is missing from JSON.');
        assert(json.containsKey(r'signatory_title'),
            'Required key "DocumentSettings[signatory_title]" is missing from JSON.');
        assert(json.containsKey(r'campuses'),
            'Required key "DocumentSettings[campuses]" is missing from JSON.');
        assert(json[r'campuses'] != null,
            'Required key "DocumentSettings[campuses]" has a null value in JSON.');
        return true;
      }());

      return DocumentSettings(
        school: LocalizedText.fromJson(json[r'school'])!,
        logo: FileLink.fromJson(json[r'logo']),
        signatoryName: LocalizedText.fromJson(json[r'signatory_name']),
        signatoryTitle: LocalizedText.fromJson(json[r'signatory_title']),
        campuses: CampusSignatory.listFromJson(json[r'campuses']),
      );
    }
    return null;
  }

  static List<DocumentSettings> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DocumentSettings>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DocumentSettings.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DocumentSettings> mapFromJson(dynamic json) {
    final map = <String, DocumentSettings>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DocumentSettings.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DocumentSettings-objects as value to a dart map
  static Map<String, List<DocumentSettings>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DocumentSettings>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DocumentSettings.listFromJson(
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
    'signatory_name',
    'signatory_title',
    'campuses',
  };
}
