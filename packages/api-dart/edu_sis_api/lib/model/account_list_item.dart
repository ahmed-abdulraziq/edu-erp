//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class AccountListItem {
  /// Returns a new [AccountListItem] instance.
  AccountListItem({
    required this.guardianId,
    required this.guardian,
    this.students = const [],
    required this.outstanding,
    required this.credit,
  });

  String guardianId;

  LocalizedText guardian;

  List<LocalizedText> students;

  double outstanding;

  double credit;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is AccountListItem &&
          other.guardianId == guardianId &&
          other.guardian == guardian &&
          _deepEquality.equals(other.students, students) &&
          other.outstanding == outstanding &&
          other.credit == credit;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (guardianId.hashCode) +
      (guardian.hashCode) +
      (students.hashCode) +
      (outstanding.hashCode) +
      (credit.hashCode);

  @override
  String toString() =>
      'AccountListItem[guardianId=$guardianId, guardian=$guardian, students=$students, outstanding=$outstanding, credit=$credit]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'guardian_id'] = this.guardianId;
    json[r'guardian'] = this.guardian;
    json[r'students'] = this.students;
    json[r'outstanding'] = this.outstanding;
    json[r'credit'] = this.credit;
    return json;
  }

  /// Returns a new [AccountListItem] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static AccountListItem? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'guardian_id'),
            'Required key "AccountListItem[guardian_id]" is missing from JSON.');
        assert(json[r'guardian_id'] != null,
            'Required key "AccountListItem[guardian_id]" has a null value in JSON.');
        assert(json.containsKey(r'guardian'),
            'Required key "AccountListItem[guardian]" is missing from JSON.');
        assert(json[r'guardian'] != null,
            'Required key "AccountListItem[guardian]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "AccountListItem[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "AccountListItem[students]" has a null value in JSON.');
        assert(json.containsKey(r'outstanding'),
            'Required key "AccountListItem[outstanding]" is missing from JSON.');
        assert(json[r'outstanding'] != null,
            'Required key "AccountListItem[outstanding]" has a null value in JSON.');
        assert(json.containsKey(r'credit'),
            'Required key "AccountListItem[credit]" is missing from JSON.');
        assert(json[r'credit'] != null,
            'Required key "AccountListItem[credit]" has a null value in JSON.');
        return true;
      }());

      return AccountListItem(
        guardianId: mapValueOfType<String>(json, r'guardian_id')!,
        guardian: LocalizedText.fromJson(json[r'guardian'])!,
        students: LocalizedText.listFromJson(json[r'students']),
        outstanding: mapValueOfType<double>(json, r'outstanding')!,
        credit: mapValueOfType<double>(json, r'credit')!,
      );
    }
    return null;
  }

  static List<AccountListItem> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <AccountListItem>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = AccountListItem.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, AccountListItem> mapFromJson(dynamic json) {
    final map = <String, AccountListItem>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = AccountListItem.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of AccountListItem-objects as value to a dart map
  static Map<String, List<AccountListItem>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<AccountListItem>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = AccountListItem.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'guardian_id',
    'guardian',
    'students',
    'outstanding',
    'credit',
  };
}
