//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class PayByCardRequest {
  /// Returns a new [PayByCardRequest] instance.
  PayByCardRequest({
    required this.saveCard,
  });

  bool saveCard;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is PayByCardRequest && other.saveCard == saveCard;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (saveCard.hashCode);

  @override
  String toString() => 'PayByCardRequest[saveCard=$saveCard]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    json[r'save_card'] = this.saveCard;
    return json;
  }

  /// Returns a new [PayByCardRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static PayByCardRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'save_card'),
            'Required key "PayByCardRequest[save_card]" is missing from JSON.');
        assert(json[r'save_card'] != null,
            'Required key "PayByCardRequest[save_card]" has a null value in JSON.');
        return true;
      }());

      return PayByCardRequest(
        saveCard: mapValueOfType<bool>(json, r'save_card')!,
      );
    }
    return null;
  }

  static List<PayByCardRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <PayByCardRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = PayByCardRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, PayByCardRequest> mapFromJson(dynamic json) {
    final map = <String, PayByCardRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = PayByCardRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of PayByCardRequest-objects as value to a dart map
  static Map<String, List<PayByCardRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<PayByCardRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = PayByCardRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'save_card',
  };
}
