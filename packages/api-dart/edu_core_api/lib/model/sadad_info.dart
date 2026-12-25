//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SadadInfo {
  /// Returns a new [SadadInfo] instance.
  SadadInfo({
    required this.number,
    required this.billerCode,
    required this.billerName,
    required this.expiresOn,
  });

  String number;

  String? billerCode;

  String? billerName;

  DateTime expiresOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SadadInfo &&
          other.number == number &&
          other.billerCode == billerCode &&
          other.billerName == billerName &&
          other.expiresOn == expiresOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (number.hashCode) +
      (billerCode == null ? 0 : billerCode!.hashCode) +
      (billerName == null ? 0 : billerName!.hashCode) +
      (expiresOn.hashCode);

  @override
  String toString() =>
      'SadadInfo[number=$number, billerCode=$billerCode, billerName=$billerName, expiresOn=$expiresOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'number'] = this.number;
    if (this.billerCode != null) {
      json[r'biller_code'] = this.billerCode;
    } else {
      json[r'biller_code'] = null;
    }
    if (this.billerName != null) {
      json[r'biller_name'] = this.billerName;
    } else {
      json[r'biller_name'] = null;
    }
    json[r'expires_on'] = _dateFormatter.format(this.expiresOn);
    return json;
  }

  /// Returns a new [SadadInfo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SadadInfo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'number'),
            'Required key "SadadInfo[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "SadadInfo[number]" has a null value in JSON.');
        assert(json.containsKey(r'biller_code'),
            'Required key "SadadInfo[biller_code]" is missing from JSON.');
        assert(json.containsKey(r'biller_name'),
            'Required key "SadadInfo[biller_name]" is missing from JSON.');
        assert(json.containsKey(r'expires_on'),
            'Required key "SadadInfo[expires_on]" is missing from JSON.');
        assert(json[r'expires_on'] != null,
            'Required key "SadadInfo[expires_on]" has a null value in JSON.');
        return true;
      }());

      return SadadInfo(
        number: mapValueOfType<String>(json, r'number')!,
        billerCode: mapValueOfType<String>(json, r'biller_code'),
        billerName: mapValueOfType<String>(json, r'biller_name'),
        expiresOn: mapDateTime(json, r'expires_on', r'')!,
      );
    }
    return null;
  }

  static List<SadadInfo> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SadadInfo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SadadInfo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SadadInfo> mapFromJson(dynamic json) {
    final map = <String, SadadInfo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SadadInfo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SadadInfo-objects as value to a dart map
  static Map<String, List<SadadInfo>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SadadInfo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SadadInfo.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'number',
    'biller_code',
    'biller_name',
    'expires_on',
  };
}
