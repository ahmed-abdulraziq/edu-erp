//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AdmissionRegistered {
  /// Returns a new [AdmissionRegistered] instance.
  AdmissionRegistered({
    required this.studentId,
    required this.studentNumber,
    this.invoices = const [],
    required this.invoiceProblem,
  });

  String studentId;

  String studentNumber;

  List<FirstInvoice> invoices;

  String? invoiceProblem;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AdmissionRegistered &&
          other.studentId == studentId &&
          other.studentNumber == studentNumber &&
          _deepEquality.equals(other.invoices, invoices) &&
          other.invoiceProblem == invoiceProblem;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (studentId.hashCode) +
      (studentNumber.hashCode) +
      (invoices.hashCode) +
      (invoiceProblem == null ? 0 : invoiceProblem!.hashCode);

  @override
  String toString() =>
      'AdmissionRegistered[studentId=$studentId, studentNumber=$studentNumber, invoices=$invoices, invoiceProblem=$invoiceProblem]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'student_id'] = this.studentId;
    json[r'student_number'] = this.studentNumber;
    json[r'invoices'] = this.invoices;
    if (this.invoiceProblem != null) {
      json[r'invoice_problem'] = this.invoiceProblem;
    } else {
      json[r'invoice_problem'] = null;
    }
    return json;
  }

  /// Returns a new [AdmissionRegistered] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AdmissionRegistered? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'student_id'),
            'Required key "AdmissionRegistered[student_id]" is missing from JSON.');
        assert(json[r'student_id'] != null,
            'Required key "AdmissionRegistered[student_id]" has a null value in JSON.');
        assert(json.containsKey(r'student_number'),
            'Required key "AdmissionRegistered[student_number]" is missing from JSON.');
        assert(json[r'student_number'] != null,
            'Required key "AdmissionRegistered[student_number]" has a null value in JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "AdmissionRegistered[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "AdmissionRegistered[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_problem'),
            'Required key "AdmissionRegistered[invoice_problem]" is missing from JSON.');
        return true;
      }());

      return AdmissionRegistered(
        studentId: mapValueOfType<String>(json, r'student_id')!,
        studentNumber: mapValueOfType<String>(json, r'student_number')!,
        invoices: FirstInvoice.listFromJson(json[r'invoices']),
        invoiceProblem: mapValueOfType<String>(json, r'invoice_problem'),
      );
    }
    return null;
  }

  static List<AdmissionRegistered> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AdmissionRegistered>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AdmissionRegistered.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AdmissionRegistered> mapFromJson(dynamic json) {
    final map = <String, AdmissionRegistered>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AdmissionRegistered.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AdmissionRegistered-objects as value to a dart map
  static Map<String, List<AdmissionRegistered>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AdmissionRegistered>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AdmissionRegistered.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'student_id',
    'student_number',
    'invoices',
    'invoice_problem',
  };
}
