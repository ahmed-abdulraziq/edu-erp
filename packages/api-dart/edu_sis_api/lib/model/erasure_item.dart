//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ErasureItem {
  /// Returns a new [ErasureItem] instance.
  ErasureItem({
    required this.code,
    required this.count,
    required this.action,
    this.until,
  });

  String code;

  int count;

  String action;

  DateTime? until;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ErasureItem &&
          other.code == code &&
          other.count == count &&
          other.action == action &&
          other.until == until;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (code.hashCode) +
      (count.hashCode) +
      (action.hashCode) +
      (until == null ? 0 : until!.hashCode);

  @override
  String toString() =>
      'ErasureItem[code=$code, count=$count, action=$action, until=$until]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'code'] = this.code;
    json[r'count'] = this.count;
    json[r'action'] = this.action;
    if (this.until != null) {
      json[r'until'] = _dateFormatter.format(this.until!);
    } else {
      json[r'until'] = null;
    }
    return json;
  }

  /// Returns a new [ErasureItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ErasureItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'code'),
            'Required key "ErasureItem[code]" is missing from JSON.');
        assert(json[r'code'] != null,
            'Required key "ErasureItem[code]" has a null value in JSON.');
        assert(json.containsKey(r'count'),
            'Required key "ErasureItem[count]" is missing from JSON.');
        assert(json[r'count'] != null,
            'Required key "ErasureItem[count]" has a null value in JSON.');
        assert(json.containsKey(r'action'),
            'Required key "ErasureItem[action]" is missing from JSON.');
        assert(json[r'action'] != null,
            'Required key "ErasureItem[action]" has a null value in JSON.');
        return true;
      }());

      return ErasureItem(
        code: mapValueOfType<String>(json, r'code')!,
        count: mapValueOfType<int>(json, r'count')!,
        action: mapValueOfType<String>(json, r'action')!,
        until: mapDateTime(json, r'until', r''),
      );
    }
    return null;
  }

  static List<ErasureItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ErasureItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ErasureItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ErasureItem> mapFromJson(dynamic json) {
    final map = <String, ErasureItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ErasureItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ErasureItem-objects as value to a dart map
  static Map<String, List<ErasureItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ErasureItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ErasureItem.listFromJson(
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
    'count',
    'action',
  };
}
