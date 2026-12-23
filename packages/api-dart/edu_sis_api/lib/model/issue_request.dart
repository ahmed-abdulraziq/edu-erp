//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssueRequest {
  /// Returns a new [IssueRequest] instance.
  IssueRequest({
    required this.dueOn,
    required this.invoices,
    required this.total,
  });

  DateTime? dueOn;

  int? invoices;

  double? total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssueRequest &&
          other.dueOn == dueOn &&
          other.invoices == invoices &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (dueOn == null ? 0 : dueOn!.hashCode) +
      (invoices == null ? 0 : invoices!.hashCode) +
      (total == null ? 0 : total!.hashCode);

  @override
  String toString() =>
      'IssueRequest[dueOn=$dueOn, invoices=$invoices, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.dueOn != null) {
      json[r'due_on'] = _dateFormatter.format(this.dueOn!);
    } else {
      json[r'due_on'] = null;
    }
    if (this.invoices != null) {
      json[r'invoices'] = this.invoices;
    } else {
      json[r'invoices'] = null;
    }
    if (this.total != null) {
      json[r'total'] = this.total;
    } else {
      json[r'total'] = null;
    }
    return json;
  }

  /// Returns a new [IssueRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssueRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'due_on'),
            'Required key "IssueRequest[due_on]" is missing from JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "IssueRequest[invoices]" is missing from JSON.');
        assert(json.containsKey(r'total'),
            'Required key "IssueRequest[total]" is missing from JSON.');
        return true;
      }());

      return IssueRequest(
        dueOn: mapDateTime(json, r'due_on', r''),
        invoices: mapValueOfType<int>(json, r'invoices'),
        total: mapValueOfType<double>(json, r'total'),
      );
    }
    return null;
  }

  static List<IssueRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssueRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssueRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssueRequest> mapFromJson(dynamic json) {
    final map = <String, IssueRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssueRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssueRequest-objects as value to a dart map
  static Map<String, List<IssueRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssueRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssueRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'due_on',
    'invoices',
    'total',
  };
}
