//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class ApplicationList {
  /// Returns a new [ApplicationList] instance.
  ApplicationList({
    this.years = const [],
    required this.academicYearId,
    required this.opensOn,
    required this.closesOn,
    required this.pageUrl,
    this.counts = const [],
    this.items = const [],
    required this.total,
    this.seats = const [],
    this.campuses = const [],
  });

  List<AdmissionYear> years;

  String? academicYearId;

  DateTime? opensOn;

  DateTime? closesOn;

  String? pageUrl;

  List<StatusCount> counts;

  List<ApplicationRow> items;

  int total;

  List<SeatPool> seats;

  List<CampusRef> campuses;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ApplicationList &&
          _deepEquality.equals(other.years, years) &&
          other.academicYearId == academicYearId &&
          other.opensOn == opensOn &&
          other.closesOn == closesOn &&
          other.pageUrl == pageUrl &&
          _deepEquality.equals(other.counts, counts) &&
          _deepEquality.equals(other.items, items) &&
          other.total == total &&
          _deepEquality.equals(other.seats, seats) &&
          _deepEquality.equals(other.campuses, campuses);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (years.hashCode) +
      (academicYearId == null ? 0 : academicYearId!.hashCode) +
      (opensOn == null ? 0 : opensOn!.hashCode) +
      (closesOn == null ? 0 : closesOn!.hashCode) +
      (pageUrl == null ? 0 : pageUrl!.hashCode) +
      (counts.hashCode) +
      (items.hashCode) +
      (total.hashCode) +
      (seats.hashCode) +
      (campuses.hashCode);

  @override
  String toString() =>
      'ApplicationList[years=$years, academicYearId=$academicYearId, opensOn=$opensOn, closesOn=$closesOn, pageUrl=$pageUrl, counts=$counts, items=$items, total=$total, seats=$seats, campuses=$campuses]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'years'] = this.years;
    if (this.academicYearId != null) {
      json[r'academic_year_id'] = this.academicYearId;
    } else {
      json[r'academic_year_id'] = null;
    }
    if (this.opensOn != null) {
      json[r'opens_on'] = _dateFormatter.format(this.opensOn!);
    } else {
      json[r'opens_on'] = null;
    }
    if (this.closesOn != null) {
      json[r'closes_on'] = _dateFormatter.format(this.closesOn!);
    } else {
      json[r'closes_on'] = null;
    }
    if (this.pageUrl != null) {
      json[r'page_url'] = this.pageUrl;
    } else {
      json[r'page_url'] = null;
    }
    json[r'counts'] = this.counts;
    json[r'items'] = this.items;
    json[r'total'] = this.total;
    json[r'seats'] = this.seats;
    json[r'campuses'] = this.campuses;
    return json;
  }

  /// Returns a new [ApplicationList] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static ApplicationList? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'years'),
            'Required key "ApplicationList[years]" is missing from JSON.');
        assert(json[r'years'] != null,
            'Required key "ApplicationList[years]" has a null value in JSON.');
        assert(json.containsKey(r'academic_year_id'),
            'Required key "ApplicationList[academic_year_id]" is missing from JSON.');
        assert(json.containsKey(r'opens_on'),
            'Required key "ApplicationList[opens_on]" is missing from JSON.');
        assert(json.containsKey(r'closes_on'),
            'Required key "ApplicationList[closes_on]" is missing from JSON.');
        assert(json.containsKey(r'page_url'),
            'Required key "ApplicationList[page_url]" is missing from JSON.');
        assert(json.containsKey(r'counts'),
            'Required key "ApplicationList[counts]" is missing from JSON.');
        assert(json[r'counts'] != null,
            'Required key "ApplicationList[counts]" has a null value in JSON.');
        assert(json.containsKey(r'items'),
            'Required key "ApplicationList[items]" is missing from JSON.');
        assert(json[r'items'] != null,
            'Required key "ApplicationList[items]" has a null value in JSON.');
        assert(json.containsKey(r'total'),
            'Required key "ApplicationList[total]" is missing from JSON.');
        assert(json[r'total'] != null,
            'Required key "ApplicationList[total]" has a null value in JSON.');
        assert(json.containsKey(r'seats'),
            'Required key "ApplicationList[seats]" is missing from JSON.');
        assert(json[r'seats'] != null,
            'Required key "ApplicationList[seats]" has a null value in JSON.');
        assert(json.containsKey(r'campuses'),
            'Required key "ApplicationList[campuses]" is missing from JSON.');
        assert(json[r'campuses'] != null,
            'Required key "ApplicationList[campuses]" has a null value in JSON.');
        return true;
      }());

      return ApplicationList(
        years: AdmissionYear.listFromJson(json[r'years']),
        academicYearId: mapValueOfType<String>(json, r'academic_year_id'),
        opensOn: mapDateTime(json, r'opens_on', r''),
        closesOn: mapDateTime(json, r'closes_on', r''),
        pageUrl: mapValueOfType<String>(json, r'page_url'),
        counts: StatusCount.listFromJson(json[r'counts']),
        items: ApplicationRow.listFromJson(json[r'items']),
        total: mapValueOfType<int>(json, r'total')!,
        seats: SeatPool.listFromJson(json[r'seats']),
        campuses: CampusRef.listFromJson(json[r'campuses']),
      );
    }
    return null;
  }

  static List<ApplicationList> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <ApplicationList>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = ApplicationList.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, ApplicationList> mapFromJson(dynamic json) {
    final map = <String, ApplicationList>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = ApplicationList.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of ApplicationList-objects as value to a dart map
  static Map<String, List<ApplicationList>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<ApplicationList>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = ApplicationList.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'years',
    'academic_year_id',
    'opens_on',
    'closes_on',
    'page_url',
    'counts',
    'items',
    'total',
    'seats',
    'campuses',
  };
}
