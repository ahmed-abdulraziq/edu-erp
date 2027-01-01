//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DocumentField {
  /// Returns a new [DocumentField] instance.
  DocumentField({
    required this.field,
    required this.studentId,
    required this.student,
    required this.sent,
    required this.now,
    this.changed,
  });

  String field;

  String? studentId;

  LocalizedText? student;

  String? sent;

  String? now;

  ///
  /// Please note: This property should have been non-nullable! Since the specification file
  /// does not include a default value (using the "default:" property), however, the generated
  /// source code must fall back to having a nullable type.
  /// Consider adding a "default:" property in the specification file to hide this note.
  ///
  bool? changed;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DocumentField &&
          other.field == field &&
          other.studentId == studentId &&
          other.student == student &&
          other.sent == sent &&
          other.now == now &&
          other.changed == changed;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (field.hashCode) +
      (studentId == null ? 0 : studentId!.hashCode) +
      (student == null ? 0 : student!.hashCode) +
      (sent == null ? 0 : sent!.hashCode) +
      (now == null ? 0 : now!.hashCode) +
      (changed == null ? 0 : changed!.hashCode);

  @override
  String toString() =>
      'DocumentField[field=$field, studentId=$studentId, student=$student, sent=$sent, now=$now, changed=$changed]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'field'] = this.field;
    if (this.studentId != null) {
      json[r'student_id'] = this.studentId;
    } else {
      json[r'student_id'] = null;
    }
    if (this.student != null) {
      json[r'student'] = this.student;
    } else {
      json[r'student'] = null;
    }
    if (this.sent != null) {
      json[r'sent'] = this.sent;
    } else {
      json[r'sent'] = null;
    }
    if (this.now != null) {
      json[r'now'] = this.now;
    } else {
      json[r'now'] = null;
    }
    if (this.changed != null) {
      json[r'changed'] = this.changed;
    } else {
      json[r'changed'] = null;
    }
    return json;
  }

  /// Returns a new [DocumentField] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DocumentField? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'field'),
            'Required key "DocumentField[field]" is missing from JSON.');
        assert(json[r'field'] != null,
            'Required key "DocumentField[field]" has a null value in JSON.');
        assert(json.containsKey(r'student_id'),
            'Required key "DocumentField[student_id]" is missing from JSON.');
        assert(json.containsKey(r'student'),
            'Required key "DocumentField[student]" is missing from JSON.');
        assert(json.containsKey(r'sent'),
            'Required key "DocumentField[sent]" is missing from JSON.');
        assert(json.containsKey(r'now'),
            'Required key "DocumentField[now]" is missing from JSON.');
        return true;
      }());

      return DocumentField(
        field: mapValueOfType<String>(json, r'field')!,
        studentId: mapValueOfType<String>(json, r'student_id'),
        student: LocalizedText.fromJson(json[r'student']),
        sent: mapValueOfType<String>(json, r'sent'),
        now: mapValueOfType<String>(json, r'now'),
        changed: mapValueOfType<bool>(json, r'changed'),
      );
    }
    return null;
  }

  static List<DocumentField> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DocumentField>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DocumentField.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DocumentField> mapFromJson(dynamic json) {
    final map = <String, DocumentField>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DocumentField.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DocumentField-objects as value to a dart map
  static Map<String, List<DocumentField>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DocumentField>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DocumentField.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'field',
    'student_id',
    'student',
    'sent',
    'now',
  };
}
