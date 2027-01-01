//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreateYearRequest {
  /// Returns a new [CreateYearRequest] instance.
  CreateYearRequest({
    required this.code,
    required this.startsOn,
    required this.endsOn,
    this.terms = const [],
  });

  String? code;

  DateTime? startsOn;

  DateTime? endsOn;

  List<TermInput>? terms;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreateYearRequest &&
          other.code == code &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn &&
          _deepEquality.equals(other.terms, terms);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code == null ? 0 : code!.hashCode) +
      (startsOn == null ? 0 : startsOn!.hashCode) +
      (endsOn == null ? 0 : endsOn!.hashCode) +
      (terms == null ? 0 : terms!.hashCode);

  @override
  String toString() =>
      'CreateYearRequest[code=$code, startsOn=$startsOn, endsOn=$endsOn, terms=$terms]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.code != null) {
      json[r'code'] = this.code;
    } else {
      json[r'code'] = null;
    }
    if (this.startsOn != null) {
      json[r'starts_on'] = _dateFormatter.format(this.startsOn!);
    } else {
      json[r'starts_on'] = null;
    }
    if (this.endsOn != null) {
      json[r'ends_on'] = _dateFormatter.format(this.endsOn!);
    } else {
      json[r'ends_on'] = null;
    }
    if (this.terms != null) {
      json[r'terms'] = this.terms;
    } else {
      json[r'terms'] = null;
    }
    return json;
  }

  /// Returns a new [CreateYearRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreateYearRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "CreateYearRequest[code]" is missing from JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "CreateYearRequest[starts_on]" is missing from JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "CreateYearRequest[ends_on]" is missing from JSON.');
        assert(json.containsKey(r'terms'),
            'Required key "CreateYearRequest[terms]" is missing from JSON.');
        return true;
      }());

      return CreateYearRequest(
        code: mapValueOfType<String>(json, r'code'),
        startsOn: mapDateTime(json, r'starts_on', r''),
        endsOn: mapDateTime(json, r'ends_on', r''),
        terms: TermInput.listFromJson(json[r'terms']),
      );
    }
    return null;
  }

  static List<CreateYearRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreateYearRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreateYearRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreateYearRequest> mapFromJson(dynamic json) {
    final map = <String, CreateYearRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreateYearRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreateYearRequest-objects as value to a dart map
  static Map<String, List<CreateYearRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreateYearRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreateYearRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'code',
    'starts_on',
    'ends_on',
    'terms',
  };
}
