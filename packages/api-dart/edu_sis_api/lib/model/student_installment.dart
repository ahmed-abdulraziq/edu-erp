//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentInstallment {
  /// Returns a new [StudentInstallment] instance.
  StudentInstallment({
    required this.seq,
    required this.dueOn,
    required this.percent,
    required this.invoiceId,
    required this.invoiceNumber,
    this.lines = const [],
    required this.total,
  });

  int seq;

  DateTime dueOn;

  double percent;

  String? invoiceId;

  String? invoiceNumber;

  List<StudentFeeLine> lines;

  double total;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentInstallment &&
          other.seq == seq &&
          other.dueOn == dueOn &&
          other.percent == percent &&
          other.invoiceId == invoiceId &&
          other.invoiceNumber == invoiceNumber &&
          _deepEquality.equals(other.lines, lines) &&
          other.total == total;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (seq.hashCode) +
      (dueOn.hashCode) +
      (percent.hashCode) +
      (invoiceId == null ? 0 : invoiceId!.hashCode) +
      (invoiceNumber == null ? 0 : invoiceNumber!.hashCode) +
      (lines.hashCode) +
      (total.hashCode);

  @override
  String toString() =>
      'StudentInstallment[seq=$seq, dueOn=$dueOn, percent=$percent, invoiceId=$invoiceId, invoiceNumber=$invoiceNumber, lines=$lines, total=$total]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'seq'] = this.seq;
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'percent'] = this.percent;
    if (this.invoiceId != null) {
      json[r'invoice_id'] = this.invoiceId;
    } else {
      json[r'invoice_id'] = null;
    }
    if (this.invoiceNumber != null) {
      json[r'invoice_number'] = this.invoiceNumber;
    } else {
      json[r'invoice_number'] = null;
    }
    json[r'lines'] = this.lines;
    json[r'total'] = this.total;
    return json;
  }

  /// Returns a new [StudentInstallment] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentInstallment? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'seq'),
            'Required key "StudentInstallment[seq]" is missing from JSON.');
        assert(json[r'seq'] != null,
            'Required key "StudentInstallment[seq]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "StudentInstallment[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "StudentInstallment[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'percent'),
            'Required key "StudentInstallment[percent]" is missing from JSON.');
        assert(json[r'percent'] != null,
            'Required key "StudentInstallment[percent]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_id'),
            'Required key "StudentInstallment[invoice_id]" is missing from JSON.');
        assert(json.containsKey(r'invoice_number'),
            'Required key "StudentInstallment[invoice_number]" is missing from JSON.');
        assert(json.containsKey(r'lines'),
            'Required key "StudentInstallment[lines]" is missing from JSON.');
        assert(json[r'lines'] != null,
            'Required key "StudentInstallment[lines]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "StudentInstallment[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "StudentInstallment[total]" has a null value in JSON.');
        return true;
      }());

      return StudentInstallment(
        seq: mapValueOfType<int>(json, r'seq')!,
        dueOn: mapDateTime(json, r'due_on', r'')!,
        percent: mapValueOfType<double>(json, r'percent')!,
        invoiceId: mapValueOfType<String>(json, r'invoice_id'),
        invoiceNumber: mapValueOfType<String>(json, r'invoice_number'),
        lines: StudentFeeLine.listFromJson(json[r'lines']),
        total: mapValueOfType<double>(json, r'total')!,
      );
    }
    return null;
  }

  static List<StudentInstallment> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentInstallment>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentInstallment.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentInstallment> mapFromJson(dynamic json) {
    final map = <String, StudentInstallment>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentInstallment.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentInstallment-objects as value to a dart map
  static Map<String, List<StudentInstallment>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentInstallment>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentInstallment.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'seq',
    'due_on',
    'percent',
    'invoice_id',
    'invoice_number',
    'lines',
    'total',
  };
}
