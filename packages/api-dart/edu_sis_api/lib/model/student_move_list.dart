//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class StudentMoveList {
  /// Returns a new [StudentMoveList] instance.
  StudentMoveList({
    this.schools = const [],
    this.incoming = const [],
    this.outgoing = const [],
  });

  List<MoveSchool> schools;

  List<IncomingMove> incoming;

  List<OutgoingMove> outgoing;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is StudentMoveList &&
          _deepEquality.equals(other.schools, schools) &&
          _deepEquality.equals(other.incoming, incoming) &&
          _deepEquality.equals(other.outgoing, outgoing);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (schools.hashCode) + (incoming.hashCode) + (outgoing.hashCode);

  @override
  String toString() =>
      'StudentMoveList[schools=$schools, incoming=$incoming, outgoing=$outgoing]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'schools'] = this.schools;
    json[r'incoming'] = this.incoming;
    json[r'outgoing'] = this.outgoing;
    return json;
  }

  /// Returns a new [StudentMoveList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static StudentMoveList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'schools'),
            'Required key "StudentMoveList[schools]" is missing from JSON.');
        assert(json[r'schools'] != null,
            'Required key "StudentMoveList[schools]" has a null value in JSON.');
        assert(json.containsKey(r'incoming'),
            'Required key "StudentMoveList[incoming]" is missing from JSON.');
        assert(json[r'incoming'] != null,
            'Required key "StudentMoveList[incoming]" has a null value in JSON.');
        assert(json.containsKey(r'outgoing'),
            'Required key "StudentMoveList[outgoing]" is missing from JSON.');
        assert(json[r'outgoing'] != null,
            'Required key "StudentMoveList[outgoing]" has a null value in JSON.');
        return true;
      }());

      return StudentMoveList(
        schools: MoveSchool.listFromJson(json[r'schools']),
        incoming: IncomingMove.listFromJson(json[r'incoming']),
        outgoing: OutgoingMove.listFromJson(json[r'outgoing']),
      );
    }
    return null;
  }

  static List<StudentMoveList> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <StudentMoveList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = StudentMoveList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, StudentMoveList> mapFromJson(dynamic json) {
    final map = <String, StudentMoveList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = StudentMoveList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of StudentMoveList-objects as value to a dart map
  static Map<String, List<StudentMoveList>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<StudentMoveList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = StudentMoveList.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'schools',
    'incoming',
    'outgoing',
  };
}
