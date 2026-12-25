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
    required this.issuedOn,
    required this.total,
    required this.reason,
    required this.clearance,
  });

  String id;

  String number;

  DateTime issuedOn;

  double total;

  String reason;

  String clearance;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is CreditNoteItem &&
          other.id == id &&
          other.number == number &&
          other.issuedOn == issuedOn &&
          other.total == total &&
          other.reason == reason &&
          other.clearance == clearance;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (id.hashCode) +
      (number.hashCode) +
      (issuedOn.hashCode) +
      (total.hashCode) +
      (reason.hashCode) +
      (clearance.hashCode);

  @override
  String toString() =>
      'CreditNoteItem[id=$id, number=$number, issuedOn=$issuedOn, total=$total, reason=$reason, clearance=$clearance]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'id'] = this.id;
    json[r'number'] = this.number;
    json[r'issued_on'] = _dateFormatter.format(this.issuedOn);
    json[r'total'] = this.total;
    json[r'reason'] = this.reason;
    json[r'clearance'] = this.clearance;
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
        assert(json.containsKey(r'issued_on'),
            'Required key "CreditNoteItem[issued_on]" is missing from JSON.');
        assert(json[r'issued_on'] != null,
            'Required key "CreditNoteItem[issued_on]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "CreditNoteItem[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "CreditNoteItem[total]" has a null value in JSON.');
        assert(json.containsKey(r'reason'),
            'Required key "CreditNoteItem[reason]" is missing from JSON.');
        assert(json[r'reason'] != null,
            'Required key "CreditNoteItem[reason]" has a null value in JSON.');
        assert(json.containsKey(r'clearance'),
            'Required key "CreditNoteItem[clearance]" is missing from JSON.');
        assert(json[r'clearance'] != null,
            'Required key "CreditNoteItem[clearance]" has a null value in JSON.');
        return true;
      }());

      return CreditNoteItem(
        id: mapValueOfType<String>(json, r'id')!,
        number: mapValueOfType<String>(json, r'number')!,
        issuedOn: mapDateTime(json, r'issued_on', r'')!,
        total: mapValueOfType<double>(json, r'total')!,
        reason: mapValueOfType<String>(json, r'reason')!,
        clearance: mapValueOfType<String>(json, r'clearance')!,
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
    'issued_on',
    'total',
    'reason',
    'clearance',
  };
}
