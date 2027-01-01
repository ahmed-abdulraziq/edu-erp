//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IncomingGuardian {
  /// Returns a new [IncomingGuardian] instance.
  IncomingGuardian({
    required this.name,
    required this.relationship,
    required this.payer,
    required this.primary,
  });

  LocalizedText name;

  String relationship;

  bool payer;

  bool primary;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingGuardian &&
          other.name == name &&
          other.relationship == relationship &&
          other.payer == payer &&
          other.primary == primary;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (name.hashCode) +
      (relationship.hashCode) +
      (payer.hashCode) +
      (primary.hashCode);

  @override
  String toString() =>
      'IncomingGuardian[name=$name, relationship=$relationship, payer=$payer, primary=$primary]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'name'] = this.name;
    json[r'relationship'] = this.relationship;
    json[r'payer'] = this.payer;
    json[r'primary'] = this.primary;
    return json;
  }

  /// Returns a new [IncomingGuardian] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IncomingGuardian? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'name'),
            'Required key "IncomingGuardian[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "IncomingGuardian[name]" has a null value in JSON.');
        assert(json.containsKey(r'relationship'),
            'Required key "IncomingGuardian[relationship]" is missing from JSON.');
        assert(json[r'relationship'] != null,
            'Required key "IncomingGuardian[relationship]" has a null value in JSON.');
        assert(json.containsKey(r'payer'),
            'Required key "IncomingGuardian[payer]" is missing from JSON.');
        assert(json[r'payer'] != null,
            'Required key "IncomingGuardian[payer]" has a null value in JSON.');
        assert(json.containsKey(r'primary'),
            'Required key "IncomingGuardian[primary]" is missing from JSON.');
        assert(json[r'primary'] != null,
            'Required key "IncomingGuardian[primary]" has a null value in JSON.');
        return true;
      }());

      return IncomingGuardian(
        name: LocalizedText.fromJson(json[r'name'])!,
        relationship: mapValueOfType<String>(json, r'relationship')!,
        payer: mapValueOfType<bool>(json, r'payer')!,
        primary: mapValueOfType<bool>(json, r'primary')!,
      );
    }
    return null;
  }

  static List<IncomingGuardian> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IncomingGuardian>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IncomingGuardian.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IncomingGuardian> mapFromJson(dynamic json) {
    final map = <String, IncomingGuardian>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IncomingGuardian.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IncomingGuardian-objects as value to a dart map
  static Map<String, List<IncomingGuardian>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IncomingGuardian>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IncomingGuardian.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'name',
    'relationship',
    'payer',
    'primary',
  };
}
