//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DiscountType {
  /// Returns a new [DiscountType] instance.
  DiscountType({
    required this.code,
    required this.name,
    required this.kind,
    required this.calc,
    required this.value,
    required this.stackable,
    required this.minSiblingRank,
    required this.maxSiblingRank,
    this.appliesTo = const [],
  });

  String code;

  LocalizedText name;

  String kind;

  String calc;

  double? value;

  bool stackable;

  int? minSiblingRank;

  int? maxSiblingRank;

  List<String>? appliesTo;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DiscountType &&
          other.code == code &&
          other.name == name &&
          other.kind == kind &&
          other.calc == calc &&
          other.value == value &&
          other.stackable == stackable &&
          other.minSiblingRank == minSiblingRank &&
          other.maxSiblingRank == maxSiblingRank &&
          _deepEquality.equals(other.appliesTo, appliesTo);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (name.hashCode) +
      (kind.hashCode) +
      (calc.hashCode) +
      (value == null ? 0 : value!.hashCode) +
      (stackable.hashCode) +
      (minSiblingRank == null ? 0 : minSiblingRank!.hashCode) +
      (maxSiblingRank == null ? 0 : maxSiblingRank!.hashCode) +
      (appliesTo == null ? 0 : appliesTo!.hashCode);

  @override
  String toString() =>
      'DiscountType[code=$code, name=$name, kind=$kind, calc=$calc, value=$value, stackable=$stackable, minSiblingRank=$minSiblingRank, maxSiblingRank=$maxSiblingRank, appliesTo=$appliesTo]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'name'] = this.name;
    json[r'kind'] = this.kind;
    json[r'calc'] = this.calc;
    if (this.value != null) {
      json[r'value'] = this.value;
    } else {
      json[r'value'] = null;
    }
    json[r'stackable'] = this.stackable;
    if (this.minSiblingRank != null) {
      json[r'min_sibling_rank'] = this.minSiblingRank;
    } else {
      json[r'min_sibling_rank'] = null;
    }
    if (this.maxSiblingRank != null) {
      json[r'max_sibling_rank'] = this.maxSiblingRank;
    } else {
      json[r'max_sibling_rank'] = null;
    }
    if (this.appliesTo != null) {
      json[r'applies_to'] = this.appliesTo;
    } else {
      json[r'applies_to'] = null;
    }
    return json;
  }

  /// Returns a new [DiscountType] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DiscountType? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "DiscountType[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "DiscountType[code]" has a null value in JSON.');
        assert(json.containsKey(r'name'),
            'Required key "DiscountType[name]" is missing from JSON.');
        assert(json[r'name'] != null,
            'Required key "DiscountType[name]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "DiscountType[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "DiscountType[kind]" has a null value in JSON.');
        assert(json.containsKey(r'calc'),
            'Required key "DiscountType[calc]" is missing from JSON.');
        assert(json[r'calc'] != null,
            'Required key "DiscountType[calc]" has a null value in JSON.');
        assert(json.containsKey(r'value'),
            'Required key "DiscountType[value]" is missing from JSON.');
        assert(json.containsKey(r'stackable'),
            'Required key "DiscountType[stackable]" is missing from JSON.');
        assert(json[r'stackable'] != null,
            'Required key "DiscountType[stackable]" has a null value in JSON.');
        assert(json.containsKey(r'min_sibling_rank'),
            'Required key "DiscountType[min_sibling_rank]" is missing from JSON.');
        assert(json.containsKey(r'max_sibling_rank'),
            'Required key "DiscountType[max_sibling_rank]" is missing from JSON.');
        assert(json.containsKey(r'applies_to'),
            'Required key "DiscountType[applies_to]" is missing from JSON.');
        return true;
      }());

      return DiscountType(
        code: mapValueOfType<String>(json, r'code')!,
        name: LocalizedText.fromJson(json[r'name'])!,
        kind: mapValueOfType<String>(json, r'kind')!,
        calc: mapValueOfType<String>(json, r'calc')!,
        value: mapValueOfType<double>(json, r'value'),
        stackable: mapValueOfType<bool>(json, r'stackable')!,
        minSiblingRank: mapValueOfType<int>(json, r'min_sibling_rank'),
        maxSiblingRank: mapValueOfType<int>(json, r'max_sibling_rank'),
        appliesTo: json[r'applies_to'] is Iterable
            ? (json[r'applies_to'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
      );
    }
    return null;
  }

  static List<DiscountType> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DiscountType>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DiscountType.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DiscountType> mapFromJson(dynamic json) {
    final map = <String, DiscountType>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DiscountType.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DiscountType-objects as value to a dart map
  static Map<String, List<DiscountType>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DiscountType>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DiscountType.listFromJson(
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
    'name',
    'kind',
    'calc',
    'value',
    'stackable',
    'min_sibling_rank',
    'max_sibling_rank',
    'applies_to',
  };
}
