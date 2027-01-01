//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class OpenCorrection {
  /// Returns a new [OpenCorrection] instance.
  OpenCorrection({
    required this.id,
    required this.number,
    required this.field,
    required this.receivedOn,
  });

  String id;

  String number;

  String field;

  DateTime receivedOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is OpenCorrection &&
          other.id == id &&
          other.number == number &&
          other.field == field &&
          other.receivedOn == receivedOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (field.hashCode) +
      (receivedOn.hashCode);

  @override
  String toString() =>
      'OpenCorrection[id=$id, number=$number, field=$field, receivedOn=$receivedOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'field'] = this.field;
    json[r'received_on'] = _dateFormatter.format(this.receivedOn);
    return json;
  }

  /// Returns a new [OpenCorrection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static OpenCorrection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "OpenCorrection[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "OpenCorrection[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "OpenCorrection[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "OpenCorrection[number]" has a null value in JSON.');
        assert(json.containsKey(r'field'),
            'Required key "OpenCorrection[field]" is missing from JSON.');
        assert(json[r'field'] != null,
            'Required key "OpenCorrection[field]" has a null value in JSON.');
        assert(json.containsKey(r'received_on'),
            'Required key "OpenCorrection[received_on]" is missing from JSON.');
        assert(json[r'received_on'] != null,
            'Required key "OpenCorrection[received_on]" has a null value in JSON.');
        return true;
      }());

      return OpenCorrection(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        field: mapValueOfType<String>(json, r'field')!,
        receivedOn: mapDateTime(json, r'received_on', r'')!,
      );
    }
    return null;
  }

  static List<OpenCorrection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <OpenCorrection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = OpenCorrection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, OpenCorrection> mapFromJson(dynamic json) {
    final map = <String, OpenCorrection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = OpenCorrection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of OpenCorrection-objects as value to a dart map
  static Map<String, List<OpenCorrection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<OpenCorrection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = OpenCorrection.listFromJson(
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
    'field',
    'received_on',
  };
}
