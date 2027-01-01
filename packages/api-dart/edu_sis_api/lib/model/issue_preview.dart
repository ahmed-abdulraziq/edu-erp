//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IssuePreview {
  /// Returns a new [IssuePreview] instance.
  IssuePreview({
    required this.dueOn,
    required this.feesApproved,
    required this.eInvoiceProblem,
    required this.invoices,
    required this.students,
    required this.subtotal,
    required this.discount,
    required this.tax,
    required this.total,
    required this.alreadyBilled,
    required this.blockedCount,
    this.blocked = const [],
    this.samples = const [],
  });

  DateTime dueOn;

  bool feesApproved;

  String? eInvoiceProblem;

  int invoices;

  int students;

  double subtotal;

  double discount;

  double tax;

  double total;

  int alreadyBilled;

  int blockedCount;

  List<BlockedStudent> blocked;

  List<PreviewInvoice> samples;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IssuePreview &&
          other.dueOn == dueOn &&
          other.feesApproved == feesApproved &&
          other.eInvoiceProblem == eInvoiceProblem &&
          other.invoices == invoices &&
          other.students == students &&
          other.subtotal == subtotal &&
          other.discount == discount &&
          other.tax == tax &&
          other.total == total &&
          other.alreadyBilled == alreadyBilled &&
          other.blockedCount == blockedCount &&
          _deepEquality.equals(other.blocked, blocked) &&
          _deepEquality.equals(other.samples, samples);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (dueOn.hashCode) +
      (feesApproved.hashCode) +
      (eInvoiceProblem == null ? 0 : eInvoiceProblem!.hashCode) +
      (invoices.hashCode) +
      (students.hashCode) +
      (subtotal.hashCode) +
      (discount.hashCode) +
      (tax.hashCode) +
      (total.hashCode) +
      (alreadyBilled.hashCode) +
      (blockedCount.hashCode) +
      (blocked.hashCode) +
      (samples.hashCode);

  @override
  String toString() =>
      'IssuePreview[dueOn=$dueOn, feesApproved=$feesApproved, eInvoiceProblem=$eInvoiceProblem, invoices=$invoices, students=$students, subtotal=$subtotal, discount=$discount, tax=$tax, total=$total, alreadyBilled=$alreadyBilled, blockedCount=$blockedCount, blocked=$blocked, samples=$samples]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'due_on'] = _dateFormatter.format(this.dueOn);
    json[r'fees_approved'] = this.feesApproved;
    if (this.eInvoiceProblem != null) {
      json[r'e_invoice_problem'] = this.eInvoiceProblem;
    } else {
      json[r'e_invoice_problem'] = null;
    }
    json[r'invoices'] = this.invoices;
    json[r'students'] = this.students;
    json[r'subtotal'] = this.subtotal;
    json[r'discount'] = this.discount;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    json[r'already_billed'] = this.alreadyBilled;
    json[r'blocked_count'] = this.blockedCount;
    json[r'blocked'] = this.blocked;
    json[r'samples'] = this.samples;
    return json;
  }

  /// Returns a new [IssuePreview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IssuePreview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'due_on'),
            'Required key "IssuePreview[due_on]" is missing from JSON.');
        assert(json[r'due_on'] != null,
            'Required key "IssuePreview[due_on]" has a null value in JSON.');
        assert(json.containsKey(r'fees_approved'),
            'Required key "IssuePreview[fees_approved]" is missing from JSON.');
        assert(json[r'fees_approved'] != null,
            'Required key "IssuePreview[fees_approved]" has a null value in JSON.');
        assert(json.containsKey(r'e_invoice_problem'),
            'Required key "IssuePreview[e_invoice_problem]" is missing from JSON.');
        assert(json.containsKey(r'invoices'),
            'Required key "IssuePreview[invoices]" is missing from JSON.');
        assert(json[r'invoices'] != null,
            'Required key "IssuePreview[invoices]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "IssuePreview[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "IssuePreview[students]" has a null value in JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "IssuePreview[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "IssuePreview[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'discount'),
            'Required key "IssuePreview[discount]" is missing from JSON.');
        assert(json[r'discount'] != null,
            'Required key "IssuePreview[discount]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "IssuePreview[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "IssuePreview[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "IssuePreview[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "IssuePreview[total]" has a null value in JSON.');
        assert(json.containsKey(r'already_billed'),
            'Required key "IssuePreview[already_billed]" is missing from JSON.');
        assert(json[r'already_billed'] != null,
            'Required key "IssuePreview[already_billed]" has a null value in JSON.');
        assert(json.containsKey(r'blocked_count'),
            'Required key "IssuePreview[blocked_count]" is missing from JSON.');
        assert(json[r'blocked_count'] != null,
            'Required key "IssuePreview[blocked_count]" has a null value in JSON.');
        assert(json.containsKey(r'blocked'),
            'Required key "IssuePreview[blocked]" is missing from JSON.');
        assert(json[r'blocked'] != null,
            'Required key "IssuePreview[blocked]" has a null value in JSON.');
        assert(json.containsKey(r'samples'),
            'Required key "IssuePreview[samples]" is missing from JSON.');
        assert(json[r'samples'] != null,
            'Required key "IssuePreview[samples]" has a null value in JSON.');
        return true;
      }());

      return IssuePreview(
        dueOn: mapDateTime(json, r'due_on', r'')!,
        feesApproved: mapValueOfType<bool>(json, r'fees_approved')!,
        eInvoiceProblem: mapValueOfType<String>(json, r'e_invoice_problem'),
        invoices: mapValueOfType<int>(json, r'invoices')!,
        students: mapValueOfType<int>(json, r'students')!,
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        discount: mapValueOfType<double>(json, r'discount')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
        alreadyBilled: mapValueOfType<int>(json, r'already_billed')!,
        blockedCount: mapValueOfType<int>(json, r'blocked_count')!,
        blocked: BlockedStudent.listFromJson(json[r'blocked']),
        samples: PreviewInvoice.listFromJson(json[r'samples']),
      );
    }
    return null;
  }

  static List<IssuePreview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IssuePreview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IssuePreview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IssuePreview> mapFromJson(dynamic json) {
    final map = <String, IssuePreview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IssuePreview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IssuePreview-objects as value to a dart map
  static Map<String, List<IssuePreview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IssuePreview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IssuePreview.listFromJson(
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
    'fees_approved',
    'e_invoice_problem',
    'invoices',
    'students',
    'subtotal',
    'discount',
    'tax',
    'total',
    'already_billed',
    'blocked_count',
    'blocked',
    'samples',
  };
}
