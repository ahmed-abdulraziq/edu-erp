//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class TermItem {
  /// Returns a new [TermItem] instance.
  TermItem({
    required this.id,
    required this.code,
    required this.startsOn,
    required this.endsOn,
  });

  String id;

  String code;

  DateTime startsOn;

  DateTime endsOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is TermItem &&
          other.id == id &&
          other.code == code &&
          other.startsOn == startsOn &&
          other.endsOn == endsOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) + (code.hashCode) + (startsOn.hashCode) + (endsOn.hashCode);

  @override
  String toString() =>
      'TermItem[id=$id, code=$code, startsOn=$startsOn, endsOn=$endsOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'code'] = this.code;
    json[r'starts_on'] = _dateFormatter.format(this.startsOn);
    json[r'ends_on'] = _dateFormatter.format(this.endsOn);
    return json;
  }

  /// Returns a new [TermItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static TermItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "TermItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "TermItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'code'),
            'Required key "TermItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "TermItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'starts_on'),
            'Required key "TermItem[starts_on]" is missing from JSON.');
        assert(json[r'starts_on'] != null,
            'Required key "TermItem[starts_on]" has a null value in JSON.');
        assert(json.containsKey(r'ends_on'),
            'Required key "TermItem[ends_on]" is missing from JSON.');
        assert(json[r'ends_on'] != null,
            'Required key "TermItem[ends_on]" has a null value in JSON.');
        return true;
      }());

      return TermItem(
        id: mapValueOfType<String>(json, r'id')!,
        code: mapValueOfType<String>(json, r'code')!,
        startsOn: mapDateTime(json, r'starts_on', r'')!,
        endsOn: mapDateTime(json, r'ends_on', r'')!,
      );
    }
    return null;
  }

  static List<TermItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <TermItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = TermItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, TermItem> mapFromJson(dynamic json) {
    final map = <String, TermItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = TermItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of TermItem-objects as value to a dart map
  static Map<String, List<TermItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<TermItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = TermItem.listFromJson(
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
    'code',
    'starts_on',
    'ends_on',
  };
}
