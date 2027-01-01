//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class FeeOptions {
  /// Returns a new [FeeOptions] instance.
  FeeOptions({
    required this.discountCapPercent,
    required this.invoiceLeadDays,
    required this.autoIssue,
    required this.withdrawalPolicy,
    required this.reminderDaysBefore,
    required this.reminderOnDueDay,
    required this.reminderDaysAfter,
  });

  double discountCapPercent;

  int invoiceLeadDays;

  bool autoIssue;

  String withdrawalPolicy;

  int? reminderDaysBefore;

  bool reminderOnDueDay;

  int? reminderDaysAfter;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is FeeOptions &&
          other.discountCapPercent == discountCapPercent &&
          other.invoiceLeadDays == invoiceLeadDays &&
          other.autoIssue == autoIssue &&
          other.withdrawalPolicy == withdrawalPolicy &&
          other.reminderDaysBefore == reminderDaysBefore &&
          other.reminderOnDueDay == reminderOnDueDay &&
          other.reminderDaysAfter == reminderDaysAfter;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (discountCapPercent.hashCode) +
      (invoiceLeadDays.hashCode) +
      (autoIssue.hashCode) +
      (withdrawalPolicy.hashCode) +
      (reminderDaysBefore == null ? 0 : reminderDaysBefore!.hashCode) +
      (reminderOnDueDay.hashCode) +
      (reminderDaysAfter == null ? 0 : reminderDaysAfter!.hashCode);

  @override
  String toString() =>
      'FeeOptions[discountCapPercent=$discountCapPercent, invoiceLeadDays=$invoiceLeadDays, autoIssue=$autoIssue, withdrawalPolicy=$withdrawalPolicy, reminderDaysBefore=$reminderDaysBefore, reminderOnDueDay=$reminderOnDueDay, reminderDaysAfter=$reminderDaysAfter]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'discount_cap_percent'] = this.discountCapPercent;
    json[r'invoice_lead_days'] = this.invoiceLeadDays;
    json[r'auto_issue'] = this.autoIssue;
    json[r'withdrawal_policy'] = this.withdrawalPolicy;
    if (this.reminderDaysBefore != null) {
      json[r'reminder_days_before'] = this.reminderDaysBefore;
    } else {
      json[r'reminder_days_before'] = null;
    }
    json[r'reminder_on_due_day'] = this.reminderOnDueDay;
    if (this.reminderDaysAfter != null) {
      json[r'reminder_days_after'] = this.reminderDaysAfter;
    } else {
      json[r'reminder_days_after'] = null;
    }
    return json;
  }

  /// Returns a new [FeeOptions] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static FeeOptions? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'discount_cap_percent'),
            'Required key "FeeOptions[discount_cap_percent]" is missing from JSON.');
        assert(json[r'discount_cap_percent'] != null,
            'Required key "FeeOptions[discount_cap_percent]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_lead_days'),
            'Required key "FeeOptions[invoice_lead_days]" is missing from JSON.');
        assert(json[r'invoice_lead_days'] != null,
            'Required key "FeeOptions[invoice_lead_days]" has a null value in JSON.');
        assert(json.containsKey(r'auto_issue'),
            'Required key "FeeOptions[auto_issue]" is missing from JSON.');
        assert(json[r'auto_issue'] != null,
            'Required key "FeeOptions[auto_issue]" has a null value in JSON.');
        assert(json.containsKey(r'withdrawal_policy'),
            'Required key "FeeOptions[withdrawal_policy]" is missing from JSON.');
        assert(json[r'withdrawal_policy'] != null,
            'Required key "FeeOptions[withdrawal_policy]" has a null value in JSON.');
        assert(json.containsKey(r'reminder_days_before'),
            'Required key "FeeOptions[reminder_days_before]" is missing from JSON.');
        assert(json.containsKey(r'reminder_on_due_day'),
            'Required key "FeeOptions[reminder_on_due_day]" is missing from JSON.');
        assert(json[r'reminder_on_due_day'] != null,
            'Required key "FeeOptions[reminder_on_due_day]" has a null value in JSON.');
        assert(json.containsKey(r'reminder_days_after'),
            'Required key "FeeOptions[reminder_days_after]" is missing from JSON.');
        return true;
      }());

      return FeeOptions(
        discountCapPercent:
            mapValueOfType<double>(json, r'discount_cap_percent')!,
        invoiceLeadDays: mapValueOfType<int>(json, r'invoice_lead_days')!,
        autoIssue: mapValueOfType<bool>(json, r'auto_issue')!,
        withdrawalPolicy: mapValueOfType<String>(json, r'withdrawal_policy')!,
        reminderDaysBefore: mapValueOfType<int>(json, r'reminder_days_before'),
        reminderOnDueDay: mapValueOfType<bool>(json, r'reminder_on_due_day')!,
        reminderDaysAfter: mapValueOfType<int>(json, r'reminder_days_after'),
      );
    }
    return null;
  }

  static List<FeeOptions> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <FeeOptions>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = FeeOptions.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, FeeOptions> mapFromJson(dynamic json) {
    final map = <String, FeeOptions>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = FeeOptions.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of FeeOptions-objects as value to a dart map
  static Map<String, List<FeeOptions>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<FeeOptions>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = FeeOptions.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'discount_cap_percent',
    'invoice_lead_days',
    'auto_issue',
    'withdrawal_policy',
    'reminder_days_before',
    'reminder_on_due_day',
    'reminder_days_after',
  };
}
