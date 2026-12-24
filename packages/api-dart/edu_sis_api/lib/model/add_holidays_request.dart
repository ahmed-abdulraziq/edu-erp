//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AddHolidaysRequest {
  /// Returns a new [AddHolidaysRequest] instance.
  AddHolidaysRequest({
    this.holidays = const [],
  });

  List<HolidayInput>? holidays;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AddHolidaysRequest &&
          _deepEquality.equals(other.holidays, holidays);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (holidays == null ? 0 : holidays!.hashCode);

  @override
  String toString() => 'AddHolidaysRequest[holidays=$holidays]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.holidays != null) {
      json[r'holidays'] = this.holidays;
    } else {
      json[r'holidays'] = null;
    }
    return json;
  }

  /// Returns a new [AddHolidaysRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AddHolidaysRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'holidays'),
            'Required key "AddHolidaysRequest[holidays]" is missing from JSON.');
        return true;
      }());

      return AddHolidaysRequest(
        holidays: HolidayInput.listFromJson(json[r'holidays']),
      );
    }
    return null;
  }

  static List<AddHolidaysRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AddHolidaysRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AddHolidaysRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AddHolidaysRequest> mapFromJson(dynamic json) {
    final map = <String, AddHolidaysRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AddHolidaysRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AddHolidaysRequest-objects as value to a dart map
  static Map<String, List<AddHolidaysRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AddHolidaysRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AddHolidaysRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'holidays',
  };
}
