//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DocumentRejection {
  /// Returns a new [DocumentRejection] instance.
  DocumentRejection({
    required this.id,
    required this.kind,
    required this.number,
    required this.invoiceId,
    required this.invoiceNumber,
    required this.guardianId,
    required this.guardian,
    required this.issuedAt,
    required this.total,
    required this.currency,
    required this.rejectedAt,
    this.errors = const [],
    this.fields = const [],
    this.attempts = const [],
    required this.problem,
  });

  String id;

  String kind;

  String number;

  String invoiceId;

  String invoiceNumber;

  String guardianId;

  LocalizedText guardian;

  DateTime issuedAt;

  double total;

  String currency;

  DateTime? rejectedAt;

  List<String> errors;

  List<DocumentField> fields;

  List<TaxDocumentAttempt> attempts;

  String? problem;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentRejection &&
          other.id == id &&
          other.kind == kind &&
          other.number == number &&
          other.invoiceId == invoiceId &&
          other.invoiceNumber == invoiceNumber &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          other.issuedAt == issuedAt &&
          other.total == total &&
          other.currency == currency &&
          other.rejectedAt == rejectedAt &&
          _deepEquality.equals(other.errors, errors) &&
          _deepEquality.equals(other.fields, fields) &&
          _deepEquality.equals(other.attempts, attempts) &&
          other.problem == problem;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (kind.hashCode) +
      (number.hashCode) +
      (invoiceId.hashCode) +
      (invoiceNumber.hashCode) +
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (issuedAt.hashCode) +
      (total.hashCode) +
      (currency.hashCode) +
      (rejectedAt == null ? 0 : rejectedAt!.hashCode) +
      (errors.hashCode) +
      (fields.hashCode) +
      (attempts.hashCode) +
      (problem == null ? 0 : problem!.hashCode);

  @override
  String toString() =>
      'DocumentRejection[id=$id, kind=$kind, number=$number, invoiceId=$invoiceId, invoiceNumber=$invoiceNumber, guardianId=$guardianId, guardian=$guardian, issuedAt=$issuedAt, total=$total, currency=$currency, rejectedAt=$rejectedAt, errors=$errors, fields=$fields, attempts=$attempts, problem=$problem]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'kind'] = this.kind;
    json[r'number'] = this.number;
    json[r'invoice_id'] = this.invoiceId;
    json[r'invoice_number'] = this.invoiceNumber;
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'issued_at'] = this.issuedAt.toUtc().toIso8601String();
    json[r'total'] = this.total;
    json[r'currency'] = this.currency;
    if (this.rejectedAt != null) {
      json[r'rejected_at'] = this.rejectedAt!.toUtc().toIso8601String();
    } else {
      json[r'rejected_at'] = null;
    }
    json[r'errors'] = this.errors;
    json[r'fields'] = this.fields;
    json[r'attempts'] = this.attempts;
    if (this.problem != null) {
      json[r'problem'] = this.problem;
    } else {
      json[r'problem'] = null;
    }
    return json;
  }

  /// Returns a new [DocumentRejection] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DocumentRejection? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'id'),
            'Required key "DocumentRejection[id]" is missing from JSON.');
        assert(json[r'id'] != null,
            'Required key "DocumentRejection[id]" has a null value in JSON.');
        assert(json.containsKey(r'kind'),
            'Required key "DocumentRejection[kind]" is missing from JSON.');
        assert(json[r'kind'] != null,
            'Required key "DocumentRejection[kind]" has a null value in JSON.');
        assert(json.containsKey(r'number'),
            'Required key "DocumentRejection[number]" is missing from JSON.');
        assert(json[r'number'] != null,
            'Required key "DocumentRejection[number]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_id'),
            'Required key "DocumentRejection[invoice_id]" is missing from JSON.');
        assert(json[r'invoice_id'] != null,
            'Required key "DocumentRejection[invoice_id]" has a null value in JSON.');
        assert(json.containsKey(r'invoice_number'),
            'Required key "DocumentRejection[invoice_number]" is missing from JSON.');
        assert(json[r'invoice_number'] != null,
            'Required key "DocumentRejection[invoice_number]" has a null value in JSON.');
        assert(json.containsKey(r'guardian_id'),
            'Required key "DocumentRejection[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "DocumentRejection[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "DocumentRejection[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "DocumentRejection[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'issued_at'),
            'Required key "DocumentRejection[issued_at]" is missing from JSON.');
        assert(json[r'issued_at'] != null,
            'Required key "DocumentRejection[issued_at]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "DocumentRejection[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "DocumentRejection[total]" has a null value in JSON.');
        assert(json.containsKey(r'currency'),
            'Required key "DocumentRejection[currency]" is missing from JSON.');
        assert(json[r'currency'] != null,
            'Required key "DocumentRejection[currency]" has a null value in JSON.');
        assert(json.containsKey(r'rejected_at'),
            'Required key "DocumentRejection[rejected_at]" is missing from JSON.');
        assert(json.containsKey(r'errors'),
            'Required key "DocumentRejection[errors]" is missing from JSON.');
        assert(json[r'errors'] != null,
            'Required key "DocumentRejection[errors]" has a null value in JSON.');
        assert(json.containsKey(r'fields'),
            'Required key "DocumentRejection[fields]" is missing from JSON.');
        assert(json[r'fields'] != null,
            'Required key "DocumentRejection[fields]" has a null value in JSON.');
        assert(json.containsKey(r'attempts'),
            'Required key "DocumentRejection[attempts]" is missing from JSON.');
        assert(json[r'attempts'] != null,
            'Required key "DocumentRejection[attempts]" has a null value in JSON.');
        assert(json.containsKey(r'problem'),
            'Required key "DocumentRejection[problem]" is missing from JSON.');
        return true;
      }());

      return DocumentRejection(
        id: mapValueOfType<String>(json, r'id')!,
        kind: mapValueOfType<String>(json, r'kind')!,
        number: mapValueOfType<String>(json, r'number')!,
        invoiceId: mapValueOfType<String>(json, r'invoice_id')!,
        invoiceNumber: mapValueOfType<String>(json, r'invoice_number')!,
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        issuedAt: mapDateTime(json, r'issued_at', r'')!,
        total: mapValueOfType<double>(json, r'total')!,
        currency: mapValueOfType<String>(json, r'currency')!,
        rejectedAt: mapDateTime(json, r'rejected_at', r''),
        errors: json[r'errors'] is Iterable
            ? (json[r'errors'] as Iterable)
                .cast<String>()
                .toList(growable: false)
            : const [],
        fields: DocumentField.listFromJson(json[r'fields']),
        attempts: TaxDocumentAttempt.listFromJson(json[r'attempts']),
        problem: mapValueOfType<String>(json, r'problem'),
      );
    }
    return null;
  }

  static List<DocumentRejection> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DocumentRejection>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DocumentRejection.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DocumentRejection> mapFromJson(dynamic json) {
    final map = <String, DocumentRejection>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DocumentRejection.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DocumentRejection-objects as value to a dart map
  static Map<String, List<DocumentRejection>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DocumentRejection>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DocumentRejection.listFromJson(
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
    'number',
    'invoice_id',
    'invoice_number',
    'guardian_id',
    'guardian',
    'issued_at',
    'total',
    'currency',
    'rejected_at',
    'errors',
    'fields',
    'attempts',
    'problem',
  };
}
