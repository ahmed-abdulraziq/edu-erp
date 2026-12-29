//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class IncomingMoveDetail {
  /// Returns a new [IncomingMoveDetail] instance.
  IncomingMoveDetail({
    required this.move,
    required this.student,
  });

  IncomingMove move;

  IncomingStudent? student;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is IncomingMoveDetail &&
          other.move == move &&
          other.student == student;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (move.hashCode) + (student == null ? 0 : student!.hashCode);

  @override
  String toString() => 'IncomingMoveDetail[move=$move, student=$student]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'move'] = this.move;
    if (this.student != null) {
      json[r'student'] = this.student;
    } else {
      json[r'student'] = null;
    }
    return json;
  }

  /// Returns a new [IncomingMoveDetail] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static IncomingMoveDetail? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'move'),
            'Required key "IncomingMoveDetail[move]" is missing from JSON.');
        assert(json[r'move'] != null,
            'Required key "IncomingMoveDetail[move]" has a null value in JSON.');
        assert(json.containsKey(r'student'),
            'Required key "IncomingMoveDetail[student]" is missing from JSON.');
        return true;
      }());

      return IncomingMoveDetail(
        move: IncomingMove.fromJson(json[r'move'])!,
        student: IncomingStudent.fromJson(json[r'student']),
      );
    }
    return null;
  }

  static List<IncomingMoveDetail> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <IncomingMoveDetail>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = IncomingMoveDetail.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, IncomingMoveDetail> mapFromJson(dynamic json) {
    final map = <String, IncomingMoveDetail>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = IncomingMoveDetail.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of IncomingMoveDetail-objects as value to a dart map
  static Map<String, List<IncomingMoveDetail>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<IncomingMoveDetail>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = IncomingMoveDetail.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'move',
    'student',
  };
}
