//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssueRun {
  /// Returns a new [IssueRun] instance.
  IssueRun({
    required this.id,
    required this.kind,
    required this.installmentSeq,
    required this.dueOn,
    required this.trigger,
    required this.issuedAt,
    required this.invoiceCount,
    required this.total,
    required this.reported,
    required this.rejected,
  });

  String id;

  String kind;

  int installmentSeq;

  DateTime? dueOn;

  String trigger;

  DateTime issuedAt;

  int invoiceCount;

  double total;

  int reported;

  int rejected;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssueRun &&
          other.id == id &&
          other.kind == kind &&
          other.installmentSeq == installmentSeq &&
          other.dueOn == dueOn &&
          other.trigger == trigger &&
          other.issuedAt == issuedAt &&
          other.invoiceCount == invoiceCount &&
          other.total == total &&
          other.reported == reported &&
          other.rejected == rejected;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (kind.hashCode) +
      (installmentSeq.hashCode) +
      (dueOn == null ? 0 : dueOn!.hashCode) +
      (trigger.hashCode) +
      (issuedAt.hashCode) +
      (invoiceCount.hashCode) +
      (total.hashCode) +
      (reported.hashCode) +
      (rejected.hashCode);

  @override
  String toString() =>
      'IssueRun[id=$id, kind=$kind, installmentSeq=$installmentSeq, dueOn=$dueOn, trigger=$trigger, issuedAt=$issuedAt, invoiceCount=$invoiceCount, total=$total, reported=$reported, rejected=$rejected]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'installment_seq'] = this.installmentSeq;
    if (this.dueOn != null) {
      json[r'due_on'] = _dateFormatter.format(this.dueOn!);
    } else {
      json[r'due_on'] = null;
    }
    json[r'trigger'] = this.trigger;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'invoice_count'] = this.invoiceCount;
    json[r'total'] = this.total;
    json[r'reported'] = this.reported;
    json[r'rejected'] = this.rejected;
    return json;
  }

  /// Returns a new [IssueRun] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssueRun? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "IssueRun[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "IssueRun[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "IssueRun[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "IssueRun[kind]" has a null value in JSON.');
        assert(json.containsKey(r'installment_seq'),
            'Required key "IssueRun[installment_seq]" is missing from JSON.');
        assert(json[r'installment_seq'] != null,
            'Required key "IssueRun[installment_seq]" has a null value in JSON.');
        assert(json.containsKey(r'due_on'),
            'Required key "IssueRun[due_on]" is missing from JSON.');
        assert(json.containsKey(r'trigger'),
            'Required key "IssueRun[trigger]" is missing from JSON.');
        assert(json[r'trigger'] != null,
            'Required key "IssueRun[trigger]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "IssueRun[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "IssueRun[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_count'),
            'Required key "IssueRun[invoice_count]" is missing from JSON.');
        assert(json[r'invoice_count'] != null,
            'Required key "IssueRun[invoice_count]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "IssueRun[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "IssueRun[total]" has a null value in JSON.');
        assert(json.containsKey(r'reported'),
            'Required key "IssueRun[reported]" is missing from JSON.');
        assert(json[r'reported'] != null,
            'Required key "IssueRun[reported]" has a null value in JSON.');
        assert(json.containsKey(r'rejected'),
            'Required key "IssueRun[rejected]" is missing from JSON.');
        assert(json[r'rejected'] != null,
            'Required key "IssueRun[rejected]" has a null value in JSON.');
        return true;
      }());

      return IssueRun(
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        installmentSeq: mapValueOfType<int>(json, r'installment_seq')!,
        dueOn: mapDateTime(json, r'due_on', r''),
        trigger: mapValueOfType<String>(json, r'trigger')!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        invoiceCount: mapValueOfType<int>(json, r'invoice_count')!,
        total: mapValueOfType<double>(json, r'total')!,
        reported: mapValueOfType<int>(json, r'reported')!,
        rejected: mapValueOfType<int>(json, r'rejected')!,
      );
    }
    return null;
  }

  static List<IssueRun> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssueRun>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssueRun.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssueRun> mapFromJson(dynamic json) {
    final map = <String, IssueRun>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssueRun.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssueRun-objects as value to a dart map
  static Map<String, List<IssueRun>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssueRun>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssueRun.listFromJson(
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
    'kind',
    'installment_seq',
    'due_on',
    'trigger',
    'issued_at',
    'invoice_count',
    'total',
    'reported',
    'rejected',
  };
}
