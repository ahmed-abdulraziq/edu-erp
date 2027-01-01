//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MyInvoiceDetail {
  /// Returns a new [MyInvoiceDetail] instance.
  MyInvoiceDetail({
    required this.invoice,
    required this.dueOnHijri,
    required this.school,
    required this.qr,
    required this.canPayOnline,
    required this.canPaySadad,
    required this.sadad,
  });

  InvoiceDetail invoice;

  LocalizedText dueOnHijri;

  LocalizedText? school;

  String? qr;

  bool canPayOnline;

  bool canPaySadad;

  SadadBill? sadad;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MyInvoiceDetail &&
          other.invoice == invoice &&
          other.dueOnHijri == dueOnHijri &&
          other.school == school &&
          other.qr == qr &&
          other.canPayOnline == canPayOnline &&
          other.canPaySadad == canPaySadad &&
          other.sadad == sadad;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (invoice.hashCode) +
      (dueOnHijri.hashCode) +
      (school == null ? 0 : school!.hashCode) +
      (qr == null ? 0 : qr!.hashCode) +
      (canPayOnline.hashCode) +
      (canPaySadad.hashCode) +
      (sadad == null ? 0 : sadad!.hashCode);

  @override
  String toString() =>
      'MyInvoiceDetail[invoice=$invoice, dueOnHijri=$dueOnHijri, school=$school, qr=$qr, canPayOnline=$canPayOnline, canPaySadad=$canPaySadad, sadad=$sadad]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'invoice'] = this.invoice;
    json[r'due_on_hijri'] = this.dueOnHijri;
    if (this.school != null) {
      json[r'school'] = this.school;
    } else {
      json[r'school'] = null;
    }
    if (this.qr != null) {
      json[r'qr'] = this.qr;
    } else {
      json[r'qr'] = null;
    }
    json[r'can_pay_online'] = this.canPayOnline;
    json[r'can_pay_sadad'] = this.canPaySadad;
    if (this.sadad != null) {
      json[r'sadad'] = this.sadad;
    } else {
      json[r'sadad'] = null;
    }
    return json;
  }

  /// Returns a new [MyInvoiceDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MyInvoiceDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'invoice'),
            'Required key "MyInvoiceDetail[invoice]" is missing from JSON.');
        assert(json[r'invoice'] != null,
            'Required key "MyInvoiceDetail[invoice]" has a null value in JSON.');
        assert(json.containsKey(r'due_on_hijri'),
            'Required key "MyInvoiceDetail[due_on_hijri]" is missing from JSON.');
        assert(json[r'due_on_hijri'] != null,
            'Required key "MyInvoiceDetail[due_on_hijri]" has a null value in JSON.');
        assert(json.containsKey(r'school'),
            'Required key "MyInvoiceDetail[school]" is missing from JSON.');
        assert(json.containsKey(r'qr'),
            'Required key "MyInvoiceDetail[qr]" is missing from JSON.');
        assert(json.containsKey(r'can_pay_online'),
            'Required key "MyInvoiceDetail[can_pay_online]" is missing from JSON.');
        assert(json[r'can_pay_online'] != null,
            'Required key "MyInvoiceDetail[can_pay_online]" has a null value in JSON.');
        assert(json.containsKey(r'can_pay_sadad'),
            'Required key "MyInvoiceDetail[can_pay_sadad]" is missing from JSON.');
        assert(json[r'can_pay_sadad'] != null,
            'Required key "MyInvoiceDetail[can_pay_sadad]" has a null value in JSON.');
        assert(json.containsKey(r'sadad'),
            'Required key "MyInvoiceDetail[sadad]" is missing from JSON.');
        return true;
      }());

      return MyInvoiceDetail(
        invoice: InvoiceDetail.fromJson(json[r'invoice'])!,
        dueOnHijri: LocalizedText.fromJson(json[r'due_on_hijri'])!,
        school: LocalizedText.fromJson(json[r'school']),
        qr: mapValueOfType<String>(json, r'qr'),
        canPayOnline: mapValueOfType<bool>(json, r'can_pay_online')!,
        canPaySadad: mapValueOfType<bool>(json, r'can_pay_sadad')!,
        sadad: SadadBill.fromJson(json[r'sadad']),
      );
    }
    return null;
  }

  static List<MyInvoiceDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MyInvoiceDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MyInvoiceDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MyInvoiceDetail> mapFromJson(dynamic json) {
    final map = <String, MyInvoiceDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MyInvoiceDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MyInvoiceDetail-objects as value to a dart map
  static Map<String, List<MyInvoiceDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MyInvoiceDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MyInvoiceDetail.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'invoice',
    'due_on_hijri',
    'school',
    'qr',
    'can_pay_online',
    'can_pay_sadad',
    'sadad',
  };
}
