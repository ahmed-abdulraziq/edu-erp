//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SheetCell {
  /// Returns a new [SheetCell] instance.
  SheetCell({
    required this.itemId,
    required this.score,
    required this.absence,
    required this.level,
    required this.note,
    required this.locked,
  });

  String itemId;

  double? score;

  String? absence;

  String? level;

  String? note;

  bool locked;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SheetCell &&
          other.itemId == itemId &&
          other.score == score &&
          other.absence == absence &&
          other.level == level &&
          other.note == note &&
          other.locked == locked;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (itemId.hashCode) +
      (score == null ? 0 : score!.hashCode) +
      (absence == null ? 0 : absence!.hashCode) +
      (level == null ? 0 : level!.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (locked.hashCode);

  @override
  String toString() =>
      'SheetCell[itemId=$itemId, score=$score, absence=$absence, level=$level, note=$note, locked=$locked]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'item_id'] = this.itemId;
    if (this.score != null) {
      json[r'score'] = this.score;
    } else {
      json[r'score'] = null;
    }
    if (this.absence != null) {
      json[r'absence'] = this.absence;
    } else {
      json[r'absence'] = null;
    }
    if (this.level != null) {
      json[r'level'] = this.level;
    } else {
      json[r'level'] = null;
    }
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'locked'] = this.locked;
    return json;
  }

  /// Returns a new [SheetCell] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SheetCell? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'item_id'),
            'Required key "SheetCell[item_id]" is missing from JSON.');
        assert(json[r'item_id'] != null,
            'Required key "SheetCell[item_id]" has a null value in JSON.');
        assert(json.containsKey(r'score'),
            'Required key "SheetCell[score]" is missing from JSON.');
        assert(json.containsKey(r'absence'),
            'Required key "SheetCell[absence]" is missing from JSON.');
        assert(json.containsKey(r'level'),
            'Required key "SheetCell[level]" is missing from JSON.');
        assert(json.containsKey(r'note'),
            'Required key "SheetCell[note]" is missing from JSON.');
        assert(json.containsKey(r'locked'),
            'Required key "SheetCell[locked]" is missing from JSON.');
        assert(json[r'locked'] != null,
            'Required key "SheetCell[locked]" has a null value in JSON.');
        return true;
      }());

      return SheetCell(
        itemId: mapValueOfType<String>(json, r'item_id')!,
        score: mapValueOfType<double>(json, r'score'),
        absence: mapValueOfType<String>(json, r'absence'),
        level: mapValueOfType<String>(json, r'level'),
        note: mapValueOfType<String>(json, r'note'),
        locked: mapValueOfType<bool>(json, r'locked')!,
      );
    }
    return null;
  }

  static List<SheetCell> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SheetCell>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SheetCell.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SheetCell> mapFromJson(dynamic json) {
    final map = <String, SheetCell>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SheetCell.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SheetCell-objects as value to a dart map
  static Map<String, List<SheetCell>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SheetCell>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SheetCell.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'item_id',
    'score',
    'absence',
    'level',
    'note',
    'locked',
  };
}
