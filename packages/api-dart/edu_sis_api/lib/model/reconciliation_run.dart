//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ReconciliationRun {
  /// Returns a new [ReconciliationRun] instance.
  ReconciliationRun({
    required this.id,
    required this.localDay,
    required this.trigger,
    required this.startedAt,
    required this.finishedAt,
    required this.guardians,
    required this.documents,
    required this.gatewayPayments,
    required this.outstanding,
    required this.credit,
    required this.differenceCount,
    this.differences = const [],
  });

  String id;

  DateTime localDay;

  String trigger;

  DateTime startedAt;

  DateTime finishedAt;

  int guardians;

  int documents;

  int? gatewayPayments;

  double outstanding;

  double credit;

  int differenceCount;

  List<Difference> differences;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ReconciliationRun &&
          other.id == id &&
          other.localDay == localDay &&
          other.trigger == trigger &&
          other.startedAt == startedAt &&
          other.finishedAt == finishedAt &&
          other.guardians == guardians &&
          other.documents == documents &&
          other.gatewayPayments == gatewayPayments &&
          other.outstanding == outstanding &&
          other.credit == credit &&
          other.differenceCount == differenceCount &&
          _deepEquality.equals(other.differences, differences);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (localDay.hashCode) +
      (trigger.hashCode) +
      (startedAt.hashCode) +
      (finishedAt.hashCode) +
      (guardians.hashCode) +
      (documents.hashCode) +
      (gatewayPayments == null ? 0 : gatewayPayments!.hashCode) +
      (outstanding.hashCode) +
      (credit.hashCode) +
      (differenceCount.hashCode) +
      (differences.hashCode);

  @override
  String toString() =>
      'ReconciliationRun[id=$id, localDay=$localDay, trigger=$trigger, startedAt=$startedAt, finishedAt=$finishedAt, guardians=$guardians, documents=$documents, gatewayPayments=$gatewayPayments, outstanding=$outstanding, credit=$credit, differenceCount=$differenceCount, differences=$differences]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'local_day'] = _dateFormatter.format(this.localDay);
    json[r'trigger'] = this.trigger;
    json[r'started_at'] = this.startedAt.toUtc().toIso8601String();
    json[r'finished_at'] = this.finishedAt.toUtc().toIso8601String();
    json[r'guardians'] = this.guardians;
    json[r'documents'] = this.documents;
    if (this.gatewayPayments != null) {
      json[r'gateway_payments'] = this.gatewayPayments;
    } else {
      json[r'gateway_payments'] = null;
    }
    json[r'outstanding'] = this.outstanding;
    json[r'credit'] = this.credit;
    json[r'difference_count'] = this.differenceCount;
    json[r'differences'] = this.differences;
    return json;
  }

  /// Returns a new [ReconciliationRun] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ReconciliationRun? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "ReconciliationRun[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "ReconciliationRun[id]" has a null value in JSON.');
        assert(json.containsKey(r'local_day'),
            'Required key "ReconciliationRun[local_day]" is missing from JSON.');
        assert(json[r'local_day'] != null,
            'Required key "ReconciliationRun[local_day]" has a null value in JSON.');
        assert(json.containsKey(r'trigger'),
            'Required key "ReconciliationRun[trigger]" is missing from JSON.');
        assert(json[r'trigger'] != null,
            'Required key "ReconciliationRun[trigger]" has a null value in JSON.');
        assert(json.containsKey(r'started_at'),
            'Required key "ReconciliationRun[started_at]" is missing from JSON.');
        assert(json[r'started_at'] != null,
            'Required key "ReconciliationRun[started_at]" has a null value in JSON.');
        assert(json.containsKey(r'finished_at'),
            'Required key "ReconciliationRun[finished_at]" is missing from JSON.');
        assert(json[r'finished_at'] != null,
            'Required key "ReconciliationRun[finished_at]" has a null value in JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "ReconciliationRun[guardians]" is missing from JSON.');
        assert(json[r'guardians'] != null,
            'Required key "ReconciliationRun[guardians]" has a null value in JSON.');
        assert(json.containsKey(r'documents'),
            'Required key "ReconciliationRun[documents]" is missing from JSON.');
        assert(json[r'documents'] != null,
            'Required key "ReconciliationRun[documents]" has a null value in JSON.');
        assert(json.containsKey(r'gateway_payments'),
            'Required key "ReconciliationRun[gateway_payments]" is missing from JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "ReconciliationRun[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "ReconciliationRun[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "ReconciliationRun[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "ReconciliationRun[credit]" has a null value in JSON.');
        assert(json.containsKey(r'difference_count'),
            'Required key "ReconciliationRun[difference_count]" is missing from JSON.');
        assert(json[r'difference_count'] != null,
            'Required key "ReconciliationRun[difference_count]" has a null value in JSON.');
        assert(json.containsKey(r'differences'),
            'Required key "ReconciliationRun[differences]" is missing from JSON.');
        assert(json[r'differences'] != null,
            'Required key "ReconciliationRun[differences]" has a null value in JSON.');
        return true;
      }());

      return ReconciliationRun(
        id: mapValueOfType<String>(json, r'id')!,
        localDay: mapDateTime(json, r'local_day', r'')!,
        trigger: mapValueOfType<String>(json, r'trigger')!,
        startedAt: mapDateTime(json, r'started_at', r'')!,
        finishedAt: mapDateTime(json, r'finished_at', r'')!,
        guardians: mapValueOfType<int>(json, r'guardians')!,
        documents: mapValueOfType<int>(json, r'documents')!,
        gatewayPayments: mapValueOfType<int>(json, r'gateway_payments'),
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        credit: mapValueOfType<double>(json, r'credit')!,
        differenceCount: mapValueOfType<int>(json, r'difference_count')!,
        differences: Difference.listFromJson(json[r'differences']),
      );
    }
    return null;
  }

  static List<ReconciliationRun> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ReconciliationRun>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ReconciliationRun.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ReconciliationRun> mapFromJson(dynamic json) {
    final map = <String, ReconciliationRun>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ReconciliationRun.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ReconciliationRun-objects as value to a dart map
  static Map<String, List<ReconciliationRun>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ReconciliationRun>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ReconciliationRun.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'id',
    'local_day',
    'trigger',
    'started_at',
    'finished_at',
    'guardians',
    'documents',
    'gateway_payments',
    'outstanding',
    'credit',
    'difference_count',
    'differences',
  };
}
