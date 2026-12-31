//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DataRequestList {
  /// Returns a new [DataRequestList] instance.
  DataRequestList({
    required this.open,
    required this.nearestDue,
    required this.doneThisYear,
    required this.averageDays,
    required this.late_,
    this.items = const [],
  });

  int open;

  DateTime? nearestDue;

  int doneThisYear;

  double? averageDays;

  int late_;

  List<DataRequestRow> items;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataRequestList &&
          other.open == open &&
          other.nearestDue == nearestDue &&
          other.doneThisYear == doneThisYear &&
          other.averageDays == averageDays &&
          other.late_ == late_ &&
          _deepEquality.equals(other.items, items);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (open.hashCode) +
      (nearestDue == null ? 0 : nearestDue!.hashCode) +
      (doneThisYear.hashCode) +
      (averageDays == null ? 0 : averageDays!.hashCode) +
      (late_.hashCode) +
      (items.hashCode);

  @override
  String toString() =>
      'DataRequestList[open=$open, nearestDue=$nearestDue, doneThisYear=$doneThisYear, averageDays=$averageDays, late_=$late_, items=$items]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'open'] = this.open;
    if (this.nearestDue != null) {
      json[r'nearest_due'] = _dateFormatter.format(this.nearestDue!);
    } else {
      json[r'nearest_due'] = null;
    }
    json[r'done_this_year'] = this.doneThisYear;
    if (this.averageDays != null) {
      json[r'average_days'] = this.averageDays;
    } else {
      json[r'average_days'] = null;
    }
    json[r'late'] = this.late_;
    json[r'items'] = this.items;
    return json;
  }

  /// Returns a new [DataRequestList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DataRequestList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'open'),
            'Required key "DataRequestList[open]" is missing from JSON.');
        assert(json[r'open'] != null,
            'Required key "DataRequestList[open]" has a null value in JSON.');
        assert(json.containsKey(r'nearest_due'),
            'Required key "DataRequestList[nearest_due]" is missing from JSON.');
        assert(json.containsKey(r'done_this_year'),
            'Required key "DataRequestList[done_this_year]" is missing from JSON.');
        assert(json[r'done_this_year'] != null,
            'Required key "DataRequestList[done_this_year]" has a null value in JSON.');
        assert(json.containsKey(r'average_days'),
            'Required key "DataRequestList[average_days]" is missing from JSON.');
        assert(json.containsKey(r'late'),
            'Required key "DataRequestList[late]" is missing from JSON.');
        assert(json[r'late'] != null,
            'Required key "DataRequestList[late]" has a null value in JSON.');
        assert(json.containsKey(r'items'),
            'Required key "DataRequestList[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "DataRequestList[items]" has a null value in JSON.');
        return true;
      }());

      return DataRequestList(
        open: mapValueOfType<int>(json, r'open')!,
        nearestDue: mapDateTime(json, r'nearest_due', r''),
        doneThisYear: mapValueOfType<int>(json, r'done_this_year')!,
        averageDays: mapValueOfType<double>(json, r'average_days'),
        late_: mapValueOfType<int>(json, r'late')!,
        items: DataRequestRow.listFromJson(json[r'items']),
      );
    }
    return null;
  }

  static List<DataRequestList> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DataRequestList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DataRequestList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DataRequestList> mapFromJson(dynamic json) {
    final map = <String, DataRequestList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DataRequestList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DataRequestList-objects as value to a dart map
  static Map<String, List<DataRequestList>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DataRequestList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DataRequestList.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'open',
    'nearest_due',
    'done_this_year',
    'average_days',
    'late',
    'items',
  };
}
