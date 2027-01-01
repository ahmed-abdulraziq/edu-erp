//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class DeletionRecord {
  /// Returns a new [DeletionRecord] instance.
  DeletionRecord({
    required this.status,
    required this.mine,
    required this.requested,
    required this.approved,
    required this.retentionEndedOn,
    required this.students,
    required this.people,
    required this.files,
    required this.rows,
    required this.archivedDocuments,
    required this.archiveUntil,
    required this.certificateNumber,
    required this.completedAt,
  });

  String status;

  bool mine;

  DeletionStep requested;

  DeletionStep? approved;

  DateTime retentionEndedOn;

  int students;

  int people;

  int files;

  int rows;

  int? archivedDocuments;

  DateTime? archiveUntil;

  String? certificateNumber;

  DateTime? completedAt;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is DeletionRecord &&
          other.status == status &&
          other.mine == mine &&
          other.requested == requested &&
          other.approved == approved &&
          other.retentionEndedOn == retentionEndedOn &&
          other.students == students &&
          other.people == people &&
          other.files == files &&
          other.rows == rows &&
          other.archivedDocuments == archivedDocuments &&
          other.archiveUntil == archiveUntil &&
          other.certificateNumber == certificateNumber &&
          other.completedAt == completedAt;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (status.hashCode) +
      (mine.hashCode) +
      (requested.hashCode) +
      (approved == null ? 0 : approved!.hashCode) +
      (retentionEndedOn.hashCode) +
      (students.hashCode) +
      (people.hashCode) +
      (files.hashCode) +
      (rows.hashCode) +
      (archivedDocuments == null ? 0 : archivedDocuments!.hashCode) +
      (archiveUntil == null ? 0 : archiveUntil!.hashCode) +
      (certificateNumber == null ? 0 : certificateNumber!.hashCode) +
      (completedAt == null ? 0 : completedAt!.hashCode);

  @override
  String toString() =>
      'DeletionRecord[status=$status, mine=$mine, requested=$requested, approved=$approved, retentionEndedOn=$retentionEndedOn, students=$students, people=$people, files=$files, rows=$rows, archivedDocuments=$archivedDocuments, archiveUntil=$archiveUntil, certificateNumber=$certificateNumber, completedAt=$completedAt]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'status'] = this.status;
    json[r'mine'] = this.mine;
    json[r'requested'] = this.requested;
    if (this.approved != null) {
      json[r'approved'] = this.approved;
    } else {
      json[r'approved'] = null;
    }
    json[r'retention_ended_on'] = _dateFormatter.format(this.retentionEndedOn);
    json[r'students'] = this.students;
    json[r'people'] = this.people;
    json[r'files'] = this.files;
    json[r'rows'] = this.rows;
    if (this.archivedDocuments != null) {
      json[r'archived_documents'] = this.archivedDocuments;
    } else {
      json[r'archived_documents'] = null;
    }
    if (this.archiveUntil != null) {
      json[r'archive_until'] = _dateFormatter.format(this.archiveUntil!);
    } else {
      json[r'archive_until'] = null;
    }
    if (this.certificateNumber != null) {
      json[r'certificate_number'] = this.certificateNumber;
    } else {
      json[r'certificate_number'] = null;
    }
    if (this.completedAt != null) {
      json[r'completed_at'] = this.completedAt!.toUtc().toIso8601String();
    } else {
      json[r'completed_at'] = null;
    }
    return json;
  }

  /// Returns a new [DeletionRecord] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static DeletionRecord? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'status'),
            'Required key "DeletionRecord[status]" is missing from JSON.');
        assert(json[r'status'] != null,
            'Required key "DeletionRecord[status]" has a null value in JSON.');
        assert(json.containsKey(r'mine'),
            'Required key "DeletionRecord[mine]" is missing from JSON.');
        assert(json[r'mine'] != null,
            'Required key "DeletionRecord[mine]" has a null value in JSON.');
        assert(json.containsKey(r'requested'),
            'Required key "DeletionRecord[requested]" is missing from JSON.');
        assert(json[r'requested'] != null,
            'Required key "DeletionRecord[requested]" has a null value in JSON.');
        assert(json.containsKey(r'approved'),
            'Required key "DeletionRecord[approved]" is missing from JSON.');
        assert(json.containsKey(r'retention_ended_on'),
            'Required key "DeletionRecord[retention_ended_on]" is missing from JSON.');
        assert(json[r'retention_ended_on'] != null,
            'Required key "DeletionRecord[retention_ended_on]" has a null value in JSON.');
        assert(json.containsKey(r'students'),
            'Required key "DeletionRecord[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "DeletionRecord[students]" has a null value in JSON.');
        assert(json.containsKey(r'people'),
            'Required key "DeletionRecord[people]" is missing from JSON.');
        assert(json[r'people'] != null,
            'Required key "DeletionRecord[people]" has a null value in JSON.');
        assert(json.containsKey(r'files'),
            'Required key "DeletionRecord[files]" is missing from JSON.');
        assert(json[r'files'] != null,
            'Required key "DeletionRecord[files]" has a null value in JSON.');
        assert(json.containsKey(r'rows'),
            'Required key "DeletionRecord[rows]" is missing from JSON.');
        assert(json[r'rows'] != null,
            'Required key "DeletionRecord[rows]" has a null value in JSON.');
        assert(json.containsKey(r'archived_documents'),
            'Required key "DeletionRecord[archived_documents]" is missing from JSON.');
        assert(json.containsKey(r'archive_until'),
            'Required key "DeletionRecord[archive_until]" is missing from JSON.');
        assert(json.containsKey(r'certificate_number'),
            'Required key "DeletionRecord[certificate_number]" is missing from JSON.');
        assert(json.containsKey(r'completed_at'),
            'Required key "DeletionRecord[completed_at]" is missing from JSON.');
        return true;
      }());

      return DeletionRecord(
        status: mapValueOfType<String>(json, r'status')!,
        mine: mapValueOfType<bool>(json, r'mine')!,
        requested: DeletionStep.fromJson(json[r'requested'])!,
        approved: DeletionStep.fromJson(json[r'approved']),
        retentionEndedOn: mapDateTime(json, r'retention_ended_on', r'')!,
        students: mapValueOfType<int>(json, r'students')!,
        people: mapValueOfType<int>(json, r'people')!,
        files: mapValueOfType<int>(json, r'files')!,
        rows: mapValueOfType<int>(json, r'rows')!,
        archivedDocuments: mapValueOfType<int>(json, r'archived_documents'),
        archiveUntil: mapDateTime(json, r'archive_until', r''),
        certificateNumber: mapValueOfType<String>(json, r'certificate_number'),
        completedAt: mapDateTime(json, r'completed_at', r''),
      );
    }
    return null;
  }

  static List<DeletionRecord> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <DeletionRecord>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = DeletionRecord.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, DeletionRecord> mapFromJson(dynamic json) {
    final map = <String, DeletionRecord>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = DeletionRecord.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of DeletionRecord-objects as value to a dart map
  static Map<String, List<DeletionRecord>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<DeletionRecord>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = DeletionRecord.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'status',
    'mine',
    'requested',
    'approved',
    'retention_ended_on',
    'students',
    'people',
    'files',
    'rows',
    'archived_documents',
    'archive_until',
    'certificate_number',
    'completed_at',
  };
}
