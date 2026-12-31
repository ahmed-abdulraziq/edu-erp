//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DataRequestDetail {
  /// Returns a new [DataRequestDetail] instance.
  DataRequestDetail({
    required this.request,
    required this.identityCheck,
    required this.studentStatus,
    required this.currentValue,
    required this.currentValueEn,
    required this.automatic,
    required this.erasure,
    required this.canExtend,
    required this.hasFile,
  });

  DataRequestRow request;

  String? identityCheck;

  String? studentStatus;

  String? currentValue;

  String? currentValueEn;

  bool automatic;

  ErasurePreview? erasure;

  bool canExtend;

  bool hasFile;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DataRequestDetail &&
          other.request == request &&
          other.identityCheck == identityCheck &&
          other.studentStatus == studentStatus &&
          other.currentValue == currentValue &&
          other.currentValueEn == currentValueEn &&
          other.automatic == automatic &&
          other.erasure == erasure &&
          other.canExtend == canExtend &&
          other.hasFile == hasFile;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (request.hashCode) +
      (identityCheck == null ? 0 : identityCheck!.hashCode) +
      (studentStatus == null ? 0 : studentStatus!.hashCode) +
      (currentValue == null ? 0 : currentValue!.hashCode) +
      (currentValueEn == null ? 0 : currentValueEn!.hashCode) +
      (automatic.hashCode) +
      (erasure == null ? 0 : erasure!.hashCode) +
      (canExtend.hashCode) +
      (hasFile.hashCode);

  @override
  String toString() =>
      'DataRequestDetail[request=$request, identityCheck=$identityCheck, studentStatus=$studentStatus, currentValue=$currentValue, currentValueEn=$currentValueEn, automatic=$automatic, erasure=$erasure, canExtend=$canExtend, hasFile=$hasFile]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'request'] = this.request;
    if (this.identityCheck != null) {
      json[r'identity_check'] = this.identityCheck;
    } else {
      json[r'identity_check'] = null;
    }
    if (this.studentStatus != null) {
      json[r'student_status'] = this.studentStatus;
    } else {
      json[r'student_status'] = null;
    }
    if (this.currentValue != null) {
      json[r'current_value'] = this.currentValue;
    } else {
      json[r'current_value'] = null;
    }
    if (this.currentValueEn != null) {
      json[r'current_value_en'] = this.currentValueEn;
    } else {
      json[r'current_value_en'] = null;
    }
    json[r'automatic'] = this.automatic;
    if (this.erasure != null) {
      json[r'erasure'] = this.erasure;
    } else {
      json[r'erasure'] = null;
    }
    json[r'can_extend'] = this.canExtend;
    json[r'has_file'] = this.hasFile;
    return json;
  }

  /// Returns a new [DataRequestDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DataRequestDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'request'),
            'Required key "DataRequestDetail[request]" is missing from JSON.');
        assert(json[r'request'] != null,
            'Required key "DataRequestDetail[request]" has a null value in JSON.');
        assert(json.containsKey(r'identity_check'),
            'Required key "DataRequestDetail[identity_check]" is missing from JSON.');
        assert(json.containsKey(r'student_status'),
            'Required key "DataRequestDetail[student_status]" is missing from JSON.');
        assert(json.containsKey(r'current_value'),
            'Required key "DataRequestDetail[current_value]" is missing from JSON.');
        assert(json.containsKey(r'current_value_en'),
            'Required key "DataRequestDetail[current_value_en]" is missing from JSON.');
        assert(json.containsKey(r'automatic'),
            'Required key "DataRequestDetail[automatic]" is missing from JSON.');
        assert(json[r'automatic'] != null,
            'Required key "DataRequestDetail[automatic]" has a null value in JSON.');
        assert(json.containsKey(r'erasure'),
            'Required key "DataRequestDetail[erasure]" is missing from JSON.');
        assert(json.containsKey(r'can_extend'),
            'Required key "DataRequestDetail[can_extend]" is missing from JSON.');
        assert(json[r'can_extend'] != null,
            'Required key "DataRequestDetail[can_extend]" has a null value in JSON.');
        assert(json.containsKey(r'has_file'),
            'Required key "DataRequestDetail[has_file]" is missing from JSON.');
        assert(json[r'has_file'] != null,
            'Required key "DataRequestDetail[has_file]" has a null value in JSON.');
        return true;
      }());

      return DataRequestDetail(
        request: DataRequestRow.fromJson(json[r'request'])!,
        identityCheck: mapValueOfType<String>(json, r'identity_check'),
        studentStatus: mapValueOfType<String>(json, r'student_status'),
        currentValue: mapValueOfType<String>(json, r'current_value'),
        currentValueEn: mapValueOfType<String>(json, r'current_value_en'),
        automatic: mapValueOfType<bool>(json, r'automatic')!,
        erasure: ErasurePreview.fromJson(json[r'erasure']),
        canExtend: mapValueOfType<bool>(json, r'can_extend')!,
        hasFile: mapValueOfType<bool>(json, r'has_file')!,
      );
    }
    return null;
  }

  static List<DataRequestDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DataRequestDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DataRequestDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DataRequestDetail> mapFromJson(dynamic json) {
    final map = <String, DataRequestDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DataRequestDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DataRequestDetail-objects as value to a dart map
  static Map<String, List<DataRequestDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DataRequestDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DataRequestDetail.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'request',
    'identity_check',
    'student_status',
    'current_value',
    'current_value_en',
    'automatic',
    'erasure',
    'can_extend',
    'has_file',
  };
}
