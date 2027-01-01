//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentDiscount {
  /// Returns a new [StudentDiscount] instance.
  StudentDiscount({
    required this.id,
    required this.typeCode,
    required this.name,
    required this.calc,
    required this.value,
    required this.approvedAt,
  });

  String id;

  String typeCode;

  LocalizedText name;

  String calc;

  double? value;

  DateTime approvedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentDiscount &&
          other.id == id &&
          other.typeCode == typeCode &&
          other.name == name &&
          other.calc == calc &&
          other.value == value &&
          other.approvedAt == approvedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (typeCode.hashCode) +
      (name.hashCode) +
      (calc.hashCode) +
      (value == null ? 0 : value!.hashCode) +
      (approvedAt.hashCode);

  @override
  String toString() =>
      'StudentDiscount[id=$id, typeCode=$typeCode, name=$name, calc=$calc, value=$value, approvedAt=$approvedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'type_code'] = this.typeCode;
    json[r'name'] = this.name;
    json[r'calc'] = this.calc;
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    json[r'approved_at'] = this.approvedAt.toUtc().toIso8601String();
    return json;
  }

  /// Returns a new [StudentDiscount] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentDiscount? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "StudentDiscount[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "StudentDiscount[id]" has a null value in JSON.');
        assert(json.containsKey(r'type_code'),
            'Required key "StudentDiscount[type_code]" is missing from JSON.');
        assert(json[r'type_code'] != null,
            'Required key "StudentDiscount[type_code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "StudentDiscount[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "StudentDiscount[name]" has a null value in JSON.');
        assert(json.containsKey(r'calc'),
            'Required key "StudentDiscount[calc]" is missing from JSON.');
        assert(json[r'calc'] != null,
            'Required key "StudentDiscount[calc]" has a null value in JSON.');
        assert(json.containsKey(r'value'),
            'Required key "StudentDiscount[value]" is missing from JSON.');
        assert(json.containsKey(r'approved_at'),
            'Required key "StudentDiscount[approved_at]" is missing from JSON.');
        assert(json[r'approved_at'] != null,
            'Required key "StudentDiscount[approved_at]" has a null value in JSON.');
        return true;
      }());

      return StudentDiscount(
        id: mapValueOfType<String>(json, r'id')!,
        typeCode: mapValueOfType<String>(json, r'type_code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        calc: mapValueOfType<String>(json, r'calc')!,
        value: mapValueOfType<double>(json, r'value'),
        approvedAt: mapDateTime(json, r'approved_at', r'')!,
      );
    }
    return null;
  }

  static List<StudentDiscount> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentDiscount>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentDiscount.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentDiscount> mapFromJson(dynamic json) {
    final map = <String, StudentDiscount>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentDiscount.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentDiscount-objects as value to a dart map
  static Map<String, List<StudentDiscount>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentDiscount>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentDiscount.listFromJson(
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
    'type_code',
    'name',
    'calc',
    'value',
    'approved_at',
  };
}
