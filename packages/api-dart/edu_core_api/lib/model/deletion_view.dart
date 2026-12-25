//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DeletionView {
  /// Returns a new [DeletionView] instance.
  DeletionView({
    required this.school,
    required this.shortCode,
    required this.blocked,
    required this.retentionEndsOn,
    required this.request,
  });

  LocalizedText school;

  String shortCode;

  String? blocked;

  DateTime? retentionEndsOn;

  DeletionRecord? request;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletionView &&
          other.school == school &&
          other.shortCode == shortCode &&
          other.blocked == blocked &&
          other.retentionEndsOn == retentionEndsOn &&
          other.request == request;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (school.hashCode) +
      (shortCode.hashCode) +
      (blocked == null ? 0 : blocked!.hashCode) +
      (retentionEndsOn == null ? 0 : retentionEndsOn!.hashCode) +
      (request == null ? 0 : request!.hashCode);

  @override
  String toString() =>
      'DeletionView[school=$school, shortCode=$shortCode, blocked=$blocked, retentionEndsOn=$retentionEndsOn, request=$request]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'school'] = this.school;
    json[r'short_code'] = this.shortCode;
    if (this.blocked != null) {
      json[r'blocked'] = this.blocked;
    } else {
      json[r'blocked'] = null;
    }
    if (this.retentionEndsOn != null) {
      json[r'retention_ends_on'] = _dateFormatter.format(this.retentionEndsOn!);
    } else {
      json[r'retention_ends_on'] = null;
    }
    if (this.request != null) {
      json[r'request'] = this.request;
    } else {
      json[r'request'] = null;
    }
    return json;
  }

  /// Returns a new [DeletionView] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DeletionView? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'school'),
            'Required key "DeletionView[school]" is missing from JSON.');
        assert(json[r'school'] != null,
            'Required key "DeletionView[school]" has a null value in JSON.');
        assert(json.containsKey(r'short_code'),
            'Required key "DeletionView[short_code]" is missing from JSON.');
        assert(json[r'short_code'] != null,
            'Required key "DeletionView[short_code]" has a null value in JSON.');
        assert(json.containsKey(r'blocked'),
            'Required key "DeletionView[blocked]" is missing from JSON.');
        assert(json.containsKey(r'retention_ends_on'),
            'Required key "DeletionView[retention_ends_on]" is missing from JSON.');
        assert(json.containsKey(r'request'),
            'Required key "DeletionView[request]" is missing from JSON.');
        return true;
      }());

      return DeletionView(
        school: LocalizedText.fromJson(json[r'school'])!,
        shortCode: mapValueOfType<String>(json, r'short_code')!,
        blocked: mapValueOfType<String>(json, r'blocked'),
        retentionEndsOn: mapDateTime(json, r'retention_ends_on', r''),
        request: DeletionRecord.fromJson(json[r'request']),
      );
    }
    return null;
  }

  static List<DeletionView> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DeletionView>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DeletionView.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DeletionView> mapFromJson(dynamic json) {
    final map = <String, DeletionView>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DeletionView.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DeletionView-objects as value to a dart map
  static Map<String, List<DeletionView>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DeletionView>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DeletionView.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'school',
    'short_code',
    'blocked',
    'retention_ends_on',
    'request',
  };
}
