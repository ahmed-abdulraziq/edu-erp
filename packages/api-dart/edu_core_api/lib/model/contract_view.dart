//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ContractView {
  /// Returns a new [ContractView] instance.
  ContractView({
    required this.reference,
    required this.startsOn,
    required this.endsOn,
    required this.termYears,
    required this.installments,
    required this.assistedSetup,
    required this.documentRef,
  });

  String reference;

  DateTime startsOn;

  DateTime? endsOn;

  int termYears;

  int installments;

  bool assistedSetup;

  String? documentRef;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ContractView &&
          other.reference == reference &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn &&
          other.termYears == termYears &&
          other.installments == installments &&
          other.assistedSetup == assistedSetup &&
          other.documentRef == documentRef;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (reference.hashCode) +
      (startsOn.hashCode) +
      (endsOn == null ? 0 : endsOn!.hashCode) +
      (termYears.hashCode) +
      (installments.hashCode) +
      (assistedSetup.hashCode) +
      (documentRef == null ? 0 : documentRef!.hashCode);

  @override
  String toString() =>
      'ContractView[reference=$reference, startsOn=$startsOn, endsOn=$endsOn, termYears=$termYears, installments=$installments, assistedSetup=$assistedSetup, documentRef=$documentRef]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'reference'] = this.reference;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    if (this.endsOn != null) {
      json[r'ends_on'] = _dateFormatter.format(this.endsOn!);
    } else {
      json[r'ends_on'] = null;
    }
    json[r'term_years'] = this.termYears;
    json[r'installments'] = this.installments;
    json[r'assisted_setup'] = this.assistedSetup;
    if (this.documentRef != null) {
      json[r'document_ref'] = this.documentRef;
    } else {
      json[r'document_ref'] = null;
    }
    return json;
  }

  /// Returns a new [ContractView] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ContractView? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'reference'),
            'Required key "ContractView[reference]" is missing from JSON.');
        assert(json[r'reference'] != null,
            'Required key "ContractView[reference]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "ContractView[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "ContractView[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "ContractView[ends_on]" is missing from JSON.');
        assert(json.containsKey(r'term_years'),
            'Required key "ContractView[term_years]" is missing from JSON.');
        assert(json[r'term_years'] != null,
            'Required key "ContractView[term_years]" has a null value in JSON.');
        assert(json.containsKey(r'installments'),
            'Required key "ContractView[installments]" is missing from JSON.');
        assert(json[r'installments'] != null,
            'Required key "ContractView[installments]" has a null value in JSON.');
        assert(json.containsKey(r'assisted_setup'),
            'Required key "ContractView[assisted_setup]" is missing from JSON.');
        assert(json[r'assisted_setup'] != null,
            'Required key "ContractView[assisted_setup]" has a null value in JSON.');
        assert(json.containsKey(r'document_ref'),
            'Required key "ContractView[document_ref]" is missing from JSON.');
        return true;
      }());

      return ContractView(
        reference: mapValueOfType<String>(json, r'reference')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r''),
        termYears: mapValueOfType<int>(json, r'term_years')!,
        installments: mapValueOfType<int>(json, r'installments')!,
        assistedSetup: mapValueOfType<bool>(json, r'assisted_setup')!,
        documentRef: mapValueOfType<String>(json, r'document_ref'),
      );
    }
    return null;
  }

  static List<ContractView> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ContractView>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ContractView.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ContractView> mapFromJson(dynamic json) {
    final map = <String, ContractView>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ContractView.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ContractView-objects as value to a dart map
  static Map<String, List<ContractView>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ContractView>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ContractView.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'reference',
    'starts_on',
    'ends_on',
    'term_years',
    'installments',
    'assisted_setup',
    'document_ref',
  };
}
