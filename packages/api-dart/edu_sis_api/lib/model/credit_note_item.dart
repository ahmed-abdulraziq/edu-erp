//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class CreditNoteItem {
  /// Returns a new [CreditNoteItem] instance.
  CreditNoteItem({
    required this.id,
    required this.number,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.guardian,
    required this.issuedAt,
    required this.reasonCode,
    required this.note,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.reporting,
  });

  String id;

  String number;

  String invoiceId;

  String invoiceNumber;

  LocalizedText guardian;

  DateTime issuedAt;

  String reasonCode;

  String? note;

  double subtotal;

  double tax;

  double total;

  InvoiceReporting? reporting;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditNoteItem &&
          other.id == id &&
          other.number == number &&
          other.invoiceId == invoiceId &&
          other.invoiceNumber == invoiceNumber &&
          other.guardian == guardian &&
          other.issuedAt == issuedAt &&
          other.reasonCode == reasonCode &&
          other.note == note &&
          other.subtotal == subtotal &&
          other.tax == tax &&
          other.total == total &&
          other.reporting == reporting;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (invoiceId.hashCode) +
      (invoiceNumber.hashCode) +
      (guardian.hashCode) +
      (issuedAt.hashCode) +
      (reasonCode.hashCode) +
      (note == null ? 0 : note!.hashCode) +
      (subtotal.hashCode) +
      (tax.hashCode) +
      (total.hashCode) +
      (reporting == null ? 0 : reporting!.hashCode);

  @override
  String toString() =>
      'CreditNoteItem[id=$id, number=$number, invoiceId=$invoiceId, invoiceNumber=$invoiceNumber, guardian=$guardian, issuedAt=$issuedAt, reasonCode=$reasonCode, note=$note, subtotal=$subtotal, tax=$tax, total=$total, reporting=$reporting]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'invoice_id'] = this.invoiceId;
    json[r'invoice_number'] = this.invoiceNumber;
    json[r'guardian'] = this.guardian;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'reason_code'] = this.reasonCode;
    if (this.note != null) {
      json[r'note'] = this.note;
    } else {
      json[r'note'] = null;
    }
    json[r'subtotal'] = this.subtotal;
    json[r'tax'] = this.tax;
    json[r'total'] = this.total;
    if (this.reporting != null) {
      json[r'reporting'] = this.reporting;
    } else {
      json[r'reporting'] = null;
    }
    return json;
  }

  /// Returns a new [CreditNoteItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static CreditNoteItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "CreditNoteItem[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "CreditNoteItem[id]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "CreditNoteItem[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "CreditNoteItem[number]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_id'),
            'Required key "CreditNoteItem[invoice_id]" is missing from JSON.');
        assert(json[r'invoice_id'] != null,
            'Required key "CreditNoteItem[invoice_id]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_number'),
            'Required key "CreditNoteItem[invoice_number]" is missing from JSON.');
        assert(json[r'invoice_number'] != null,
            'Required key "CreditNoteItem[invoice_number]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "CreditNoteItem[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "CreditNoteItem[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "CreditNoteItem[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "CreditNoteItem[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'reason_code'),
            'Required key "CreditNoteItem[reason_code]" is missing from JSON.');
        assert(json[r'reason_code'] != null,
            'Required key "CreditNoteItem[reason_code]" has a null value in JSON.');
        assert(json.containsKey(r'note'),
            'Required key "CreditNoteItem[note]" is missing from JSON.');
        assert(json.containsKey(r'subtotal'),
            'Required key "CreditNoteItem[subtotal]" is missing from JSON.');
        assert(json[r'subtotal'] != null,
            'Required key "CreditNoteItem[subtotal]" has a null value in JSON.');
        assert(json.containsKey(r'tax'),
            'Required key "CreditNoteItem[tax]" is missing from JSON.');
        assert(json[r'tax'] != null,
            'Required key "CreditNoteItem[tax]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "CreditNoteItem[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "CreditNoteItem[total]" has a null value in JSON.');
        assert(json.containsKey(r'reporting'),
            'Required key "CreditNoteItem[reporting]" is missing from JSON.');
        return true;
      }());

      return CreditNoteItem(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        invoiceId: mapValueOfType<String>(json, r'invoice_id')!,
        invoiceNumber: mapValueOfType<String>(json, r'invoice_number')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        reasonCode: mapValueOfType<String>(json, r'reason_code')!,
        note: mapValueOfType<String>(json, r'note'),
        subtotal: mapValueOfType<double>(json, r'subtotal')!,
        tax: mapValueOfType<double>(json, r'tax')!,
        total: mapValueOfType<double>(json, r'total')!,
        reporting: InvoiceReporting.fromJson(json[r'reporting']),
      );
    }
    return null;
  }

  static List<CreditNoteItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <CreditNoteItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = CreditNoteItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, CreditNoteItem> mapFromJson(dynamic json) {
    final map = <String, CreditNoteItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = CreditNoteItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of CreditNoteItem-objects as value to a dart map
  static Map<String, List<CreditNoteItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<CreditNoteItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = CreditNoteItem.listFromJson(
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
    'number',
    'invoice_id',
    'invoice_number',
    'guardian',
    'issued_at',
    'reason_code',
    'note',
    'subtotal',
    'tax',
    'total',
    'reporting',
  };
}
