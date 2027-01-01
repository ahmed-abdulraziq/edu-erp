//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ErasurePreview {
  /// Returns a new [ErasurePreview] instance.
  ErasurePreview({
    this.items = const [],
    required this.guardianToo,
    required this.studentLeft,
    required this.leftOn,
    this.blocks = const [],
    required this.outstanding,
    required this.credit,
  });

  List<ErasureItem> items;

  bool guardianToo;

  bool studentLeft;

  DateTime? leftOn;

  List<String> blocks;

  double outstanding;

  double credit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ErasurePreview &&
          _deepEquality.equals(other.items, items) &&
          other.guardianToo == guardianToo &&
          other.studentLeft == studentLeft &&
          other.leftOn == leftOn &&
          _deepEquality.equals(other.blocks, blocks) &&
          other.outstanding == outstanding &&
          other.credit == credit;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (items.hashCode) +
      (guardianToo.hashCode) +
      (studentLeft.hashCode) +
      (leftOn == null ? 0 : leftOn!.hashCode) +
      (blocks.hashCode) +
      (outstanding.hashCode) +
      (credit.hashCode);

  @override
  String toString() =>
      'ErasurePreview[items=$items, guardianToo=$guardianToo, studentLeft=$studentLeft, leftOn=$leftOn, blocks=$blocks, outstanding=$outstanding, credit=$credit]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'items'] = this.items;
    json[r'guardian_too'] = this.guardianToo;
    json[r'student_left'] = this.studentLeft;
    if (this.leftOn != null) {
      json[r'left_on'] = _dateFormatter.format(this.leftOn!);
    } else {
      json[r'left_on'] = null;
    }
    json[r'blocks'] = this.blocks;
    json[r'outstanding'] = this.outstanding;
    json[r'credit'] = this.credit;
    return json;
  }

  /// Returns a new [ErasurePreview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ErasurePreview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'items'),
            'Required key "ErasurePreview[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "ErasurePreview[items]" has a null value in JSON.');
        assert(json.containsKey(r'guardian_too'),
            'Required key "ErasurePreview[guardian_too]" is missing from JSON.');
        assert(json[r'guardian_too'] != null,
            'Required key "ErasurePreview[guardian_too]" has a null value in JSON.');
        assert(json.containsKey(r'student_left'),
            'Required key "ErasurePreview[student_left]" is missing from JSON.');
        assert(json[r'student_left'] != null,
            'Required key "ErasurePreview[student_left]" has a null value in JSON.');
        assert(json.containsKey(r'left_on'),
            'Required key "ErasurePreview[left_on]" is missing from JSON.');
        assert(json.containsKey(r'blocks'),
            'Required key "ErasurePreview[blocks]" is missing from JSON.');
        assert(json[r'blocks'] != null,
            'Required key "ErasurePreview[blocks]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "ErasurePreview[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "ErasurePreview[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "ErasurePreview[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "ErasurePreview[credit]" has a null value in JSON.');
        return true;
      }());

      return ErasurePreview(
        items: ErasureItem.listFromJson(json[r'items']),
        guardianToo: mapValueOfType<bool>(json, r'guardian_too')!,
        studentLeft: mapValueOfType<bool>(json, r'student_left')!,
        leftOn: mapDateTime(json, r'left_on', r''),
        blocks: json[r'blocks'] is Iterable
            ? (json[r'blocks'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        credit: mapValueOfType<double>(json, r'credit')!,
      );
    }
    return null;
  }

  static List<ErasurePreview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ErasurePreview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ErasurePreview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ErasurePreview> mapFromJson(dynamic json) {
    final map = <String, ErasurePreview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ErasurePreview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ErasurePreview-objects as value to a dart map
  static Map<String, List<ErasurePreview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ErasurePreview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ErasurePreview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'items',
    'guardian_too',
    'student_left',
    'left_on',
    'blocks',
    'outstanding',
    'credit',
  };
}
