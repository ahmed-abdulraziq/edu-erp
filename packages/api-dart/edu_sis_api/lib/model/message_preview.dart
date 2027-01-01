//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class MessagePreview {
  /// Returns a new [MessagePreview] instance.
  MessagePreview({
    required this.students,
    required this.withoutGuardian,
    required this.guardians,
    required this.notJoined,
    required this.muted,
    required this.smsMuted,
    required this.noPhone,
    required this.smsText,
    required this.partsAr,
    required this.partsEn,
    required this.included,
    required this.remaining,
    required this.periodEnd,
    required this.overagePrice,
    this.options = const [],
  });

  int students;

  int withoutGuardian;

  int guardians;

  int notJoined;

  int muted;

  int smsMuted;

  int noPhone;

  String smsText;

  int partsAr;

  int partsEn;

  int? included;

  int? remaining;

  DateTime? periodEnd;

  double? overagePrice;

  List<SmsOption> options;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is MessagePreview &&
          other.students == students &&
          other.withoutGuardian == withoutGuardian &&
          other.guardians == guardians &&
          other.notJoined == notJoined &&
          other.muted == muted &&
          other.smsMuted == smsMuted &&
          other.noPhone == noPhone &&
          other.smsText == smsText &&
          other.partsAr == partsAr &&
          other.partsEn == partsEn &&
          other.included == included &&
          other.remaining == remaining &&
          other.periodEnd == periodEnd &&
          other.overagePrice == overagePrice &&
          _deepEquality.equals(other.options, options);

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (students.hashCode) +
      (withoutGuardian.hashCode) +
      (guardians.hashCode) +
      (notJoined.hashCode) +
      (muted.hashCode) +
      (smsMuted.hashCode) +
      (noPhone.hashCode) +
      (smsText.hashCode) +
      (partsAr.hashCode) +
      (partsEn.hashCode) +
      (included == null ? 0 : included!.hashCode) +
      (remaining == null ? 0 : remaining!.hashCode) +
      (periodEnd == null ? 0 : periodEnd!.hashCode) +
      (overagePrice == null ? 0 : overagePrice!.hashCode) +
      (options.hashCode);

  @override
  String toString() =>
      'MessagePreview[students=$students, withoutGuardian=$withoutGuardian, guardians=$guardians, notJoined=$notJoined, muted=$muted, smsMuted=$smsMuted, noPhone=$noPhone, smsText=$smsText, partsAr=$partsAr, partsEn=$partsEn, included=$included, remaining=$remaining, periodEnd=$periodEnd, overagePrice=$overagePrice, options=$options]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'students'] = this.students;
    json[r'without_guardian'] = this.withoutGuardian;
    json[r'guardians'] = this.guardians;
    json[r'not_joined'] = this.notJoined;
    json[r'muted'] = this.muted;
    json[r'sms_muted'] = this.smsMuted;
    json[r'no_phone'] = this.noPhone;
    json[r'sms_text'] = this.smsText;
    json[r'parts_ar'] = this.partsAr;
    json[r'parts_en'] = this.partsEn;
    if (this.included != null) {
      json[r'included'] = this.included;
    } else {
      json[r'included'] = null;
    }
    if (this.remaining != null) {
      json[r'remaining'] = this.remaining;
    } else {
      json[r'remaining'] = null;
    }
    if (this.periodEnd != null) {
      json[r'period_end'] = _dateFormatter.format(this.periodEnd!);
    } else {
      json[r'period_end'] = null;
    }
    if (this.overagePrice != null) {
      json[r'overage_price'] = this.overagePrice;
    } else {
      json[r'overage_price'] = null;
    }
    json[r'options'] = this.options;
    return json;
  }

  /// Returns a new [MessagePreview] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static MessagePreview? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'students'),
            'Required key "MessagePreview[students]" is missing from JSON.');
        assert(json[r'students'] != null,
            'Required key "MessagePreview[students]" has a null value in JSON.');
        assert(json.containsKey(r'without_guardian'),
            'Required key "MessagePreview[without_guardian]" is missing from JSON.');
        assert(json[r'without_guardian'] != null,
            'Required key "MessagePreview[without_guardian]" has a null value in JSON.');
        assert(json.containsKey(r'guardians'),
            'Required key "MessagePreview[guardians]" is missing from JSON.');
        assert(json[r'guardians'] != null,
            'Required key "MessagePreview[guardians]" has a null value in JSON.');
        assert(json.containsKey(r'not_joined'),
            'Required key "MessagePreview[not_joined]" is missing from JSON.');
        assert(json[r'not_joined'] != null,
            'Required key "MessagePreview[not_joined]" has a null value in JSON.');
        assert(json.containsKey(r'muted'),
            'Required key "MessagePreview[muted]" is missing from JSON.');
        assert(json[r'muted'] != null,
            'Required key "MessagePreview[muted]" has a null value in JSON.');
        assert(json.containsKey(r'sms_muted'),
            'Required key "MessagePreview[sms_muted]" is missing from JSON.');
        assert(json[r'sms_muted'] != null,
            'Required key "MessagePreview[sms_muted]" has a null value in JSON.');
        assert(json.containsKey(r'no_phone'),
            'Required key "MessagePreview[no_phone]" is missing from JSON.');
        assert(json[r'no_phone'] != null,
            'Required key "MessagePreview[no_phone]" has a null value in JSON.');
        assert(json.containsKey(r'sms_text'),
            'Required key "MessagePreview[sms_text]" is missing from JSON.');
        assert(json[r'sms_text'] != null,
            'Required key "MessagePreview[sms_text]" has a null value in JSON.');
        assert(json.containsKey(r'parts_ar'),
            'Required key "MessagePreview[parts_ar]" is missing from JSON.');
        assert(json[r'parts_ar'] != null,
            'Required key "MessagePreview[parts_ar]" has a null value in JSON.');
        assert(json.containsKey(r'parts_en'),
            'Required key "MessagePreview[parts_en]" is missing from JSON.');
        assert(json[r'parts_en'] != null,
            'Required key "MessagePreview[parts_en]" has a null value in JSON.');
        assert(json.containsKey(r'included'),
            'Required key "MessagePreview[included]" is missing from JSON.');
        assert(json.containsKey(r'remaining'),
            'Required key "MessagePreview[remaining]" is missing from JSON.');
        assert(json.containsKey(r'period_end'),
            'Required key "MessagePreview[period_end]" is missing from JSON.');
        assert(json.containsKey(r'overage_price'),
            'Required key "MessagePreview[overage_price]" is missing from JSON.');
        assert(json.containsKey(r'options'),
            'Required key "MessagePreview[options]" is missing from JSON.');
        assert(json[r'options'] != null,
            'Required key "MessagePreview[options]" has a null value in JSON.');
        return true;
      }());

      return MessagePreview(
        students: mapValueOfType<int>(json, r'students')!,
        withoutGuardian: mapValueOfType<int>(json, r'without_guardian')!,
        guardians: mapValueOfType<int>(json, r'guardians')!,
        notJoined: mapValueOfType<int>(json, r'not_joined')!,
        muted: mapValueOfType<int>(json, r'muted')!,
        smsMuted: mapValueOfType<int>(json, r'sms_muted')!,
        noPhone: mapValueOfType<int>(json, r'no_phone')!,
        smsText: mapValueOfType<String>(json, r'sms_text')!,
        partsAr: mapValueOfType<int>(json, r'parts_ar')!,
        partsEn: mapValueOfType<int>(json, r'parts_en')!,
        included: mapValueOfType<int>(json, r'included'),
        remaining: mapValueOfType<int>(json, r'remaining'),
        periodEnd: mapDateTime(json, r'period_end', r''),
        overagePrice: mapValueOfType<double>(json, r'overage_price'),
        options: SmsOption.listFromJson(json[r'options']),
      );
    }
    return null;
  }

  static List<MessagePreview> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <MessagePreview>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = MessagePreview.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, MessagePreview> mapFromJson(dynamic json) {
    final map = <String, MessagePreview>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = MessagePreview.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of MessagePreview-objects as value to a dart map
  static Map<String, List<MessagePreview>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<MessagePreview>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = MessagePreview.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'students',
    'without_guardian',
    'guardians',
    'not_joined',
    'muted',
    'sms_muted',
    'no_phone',
    'sms_text',
    'parts_ar',
    'parts_en',
    'included',
    'remaining',
    'period_end',
    'overage_price',
    'options',
  };
}
