//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class GroupQuote {
  /// Returns a new [GroupQuote] instance.
  GroupQuote({
    required this.quote,
    this.schools = const [],
    required this.aloneTotal,
  });

  Quote quote;

  List<QuotedSchool> schools;

  double aloneTotal;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is GroupQuote &&
          other.quote == quote &&
          _deepEquality.equals(other.schools, schools) &&
          other.aloneTotal == aloneTotal;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (quote.hashCode) + (schools.hashCode) + (aloneTotal.hashCode);

  @override
  String toString() =>
      'GroupQuote[quote=$quote, schools=$schools, aloneTotal=$aloneTotal]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'quote'] = this.quote;
    json[r'schools'] = this.schools;
    json[r'alone_total'] = this.aloneTotal;
    return json;
  }

  /// Returns a new [GroupQuote] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static GroupQuote? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'quote'),
            'Required key "GroupQuote[quote]" is missing from JSON.');
        assert(json[r'quote'] != null,
            'Required key "GroupQuote[quote]" has a null value in JSON.');
        assert(json.containsKey(r'schools'),
            'Required key "GroupQuote[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "GroupQuote[schools]" has a null value in JSON.');
        assert(json.containsKey(r'alone_total'),
            'Required key "GroupQuote[alone_total]" is missing from JSON.');
        assert(json[r'alone_total'] != null,
            'Required key "GroupQuote[alone_total]" has a null value in JSON.');
        return true;
      }());

      return GroupQuote(
        quote: Quote.fromJson(json[r'quote'])!,
        schools: QuotedSchool.listFromJson(json[r'schools']),
        aloneTotal: mapValueOfType<double>(json, r'alone_total')!,
      );
    }
    return null;
  }

  static List<GroupQuote> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <GroupQuote>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = GroupQuote.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, GroupQuote> mapFromJson(dynamic json) {
    final map = <String, GroupQuote>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = GroupQuote.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of GroupQuote-objects as value to a dart map
  static Map<String, List<GroupQuote>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<GroupQuote>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = GroupQuote.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'quote',
    'schools',
    'alone_total',
  };
}
