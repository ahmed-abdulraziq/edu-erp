//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SavedCardInfo {
  /// Returns a new [SavedCardInfo] instance.
  SavedCardInfo({
    required this.brand,
    required this.lastFour,
    required this.expiresOn,
  });

  String brand;

  String lastFour;

  DateTime expiresOn;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SavedCardInfo &&
          other.brand == brand &&
          other.lastFour == lastFour &&
          other.expiresOn == expiresOn;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (brand.hashCode) + (lastFour.hashCode) + (expiresOn.hashCode);

  @override
  String toString() =>
      'SavedCardInfo[brand=$brand, lastFour=$lastFour, expiresOn=$expiresOn]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'brand'] = this.brand;
    json[r'last_four'] = this.lastFour;
    json[r'expires_on'] = _dateFormatter.format(this.expiresOn);
    return json;
  }

  /// Returns a new [SavedCardInfo] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SavedCardInfo? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'brand'),
            'Required key "SavedCardInfo[brand]" is missing from JSON.');
        assert(json[r'brand'] != null,
            'Required key "SavedCardInfo[brand]" has a null value in JSON.');
        assert(json.containsKey(r'last_four'),
            'Required key "SavedCardInfo[last_four]" is missing from JSON.');
        assert(json[r'last_four'] != null,
            'Required key "SavedCardInfo[last_four]" has a null value in JSON.');
        assert(json.containsKey(r'expires_on'),
            'Required key "SavedCardInfo[expires_on]" is missing from JSON.');
        assert(json[r'expires_on'] != null,
            'Required key "SavedCardInfo[expires_on]" has a null value in JSON.');
        return true;
      }());

      return SavedCardInfo(
        brand: mapValueOfType<String>(json, r'brand')!,
        lastFour: mapValueOfType<String>(json, r'last_four')!,
        expiresOn: mapDateTime(json, r'expires_on', r'')!,
      );
    }
    return null;
  }

  static List<SavedCardInfo> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SavedCardInfo>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SavedCardInfo.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SavedCardInfo> mapFromJson(dynamic json) {
    final map = <String, SavedCardInfo>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SavedCardInfo.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SavedCardInfo-objects as value to a dart map
  static Map<String, List<SavedCardInfo>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SavedCardInfo>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SavedCardInfo.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'brand',
    'last_four',
    'expires_on',
  };
}
