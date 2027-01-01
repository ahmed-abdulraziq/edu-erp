//
// AUTO-GENERATED FILE, DO NOT MODIFY!
//
// @dart=2.18

// ignore_for_file: unused_element, unused_import
// ignore_for_file: always_put_required_named_parameters_first
// ignore_for_file: constant_identifier_names
// ignore_for_file: lines_longer_than_80_chars

part of openapi.api;

class SendMessageRequest {
  /// Returns a new [SendMessageRequest] instance.
  SendMessageRequest({
    required this.requestId,
    required this.content,
    required this.sms,
    required this.acceptedCost,
  });

  String? requestId;

  MessageContent? content;

  String? sms;

  double? acceptedCost;

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SendMessageRequest &&
          other.requestId == requestId &&
          other.content == content &&
          other.sms == sms &&
          other.acceptedCost == acceptedCost;

  @override
  int get hashCode =>
      // ignore: unnecessary_parenthesis
      (requestId == null ? 0 : requestId!.hashCode) +
      (content == null ? 0 : content!.hashCode) +
      (sms == null ? 0 : sms!.hashCode) +
      (acceptedCost == null ? 0 : acceptedCost!.hashCode);

  @override
  String toString() =>
      'SendMessageRequest[requestId=$requestId, content=$content, sms=$sms, acceptedCost=$acceptedCost]';

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{};
    if (this.requestId != null) {
      json[r'request_id'] = this.requestId;
    } else {
      json[r'request_id'] = null;
    }
    if (this.content != null) {
      json[r'content'] = this.content;
    } else {
      json[r'content'] = null;
    }
    if (this.sms != null) {
      json[r'sms'] = this.sms;
    } else {
      json[r'sms'] = null;
    }
    if (this.acceptedCost != null) {
      json[r'accepted_cost'] = this.acceptedCost;
    } else {
      json[r'accepted_cost'] = null;
    }
    return json;
  }

  /// Returns a new [SendMessageRequest] instance and imports its values from
  /// [value] if it's a [Map], null otherwise.
  // ignore: prefer_constructors_over_static_methods
  static SendMessageRequest? fromJson(dynamic value) {
    if (value is Map) {
      final json = value.cast<String, dynamic>();

      // Ensure that the map contains the required keys.
      // Note 1: the values aren't checked for validity beyond being non-null.
      // Note 2: this code is stripped in release mode!
      assert(() {
        assert(json.containsKey(r'request_id'),
            'Required key "SendMessageRequest[request_id]" is missing from JSON.');
        assert(json.containsKey(r'content'),
            'Required key "SendMessageRequest[content]" is missing from JSON.');
        assert(json.containsKey(r'sms'),
            'Required key "SendMessageRequest[sms]" is missing from JSON.');
        assert(json.containsKey(r'accepted_cost'),
            'Required key "SendMessageRequest[accepted_cost]" is missing from JSON.');
        return true;
      }());

      return SendMessageRequest(
        requestId: mapValueOfType<String>(json, r'request_id'),
        content: MessageContent.fromJson(json[r'content']),
        sms: mapValueOfType<String>(json, r'sms'),
        acceptedCost: mapValueOfType<double>(json, r'accepted_cost'),
      );
    }
    return null;
  }

  static List<SendMessageRequest> listFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final result = <SendMessageRequest>[];
    if (json is List && json.isNotEmpty) {
      for (final row in json) {
        final value = SendMessageRequest.fromJson(row);
        if (value != null) {
          result.add(value);
        }
      }
    }
    return result.toList(growable: growable);
  }

  static Map<String, SendMessageRequest> mapFromJson(dynamic json) {
    final map = <String, SendMessageRequest>{};
    if (json is Map && json.isNotEmpty) {
      json = json.cast<String, dynamic>(); // ignore: parameter_assignments
      for (final entry in json.entries) {
        final value = SendMessageRequest.fromJson(entry.value);
        if (value != null) {
          map[entry.key] = value;
        }
      }
    }
    return map;
  }

  // maps a json object with a list of SendMessageRequest-objects as value to a dart map
  static Map<String, List<SendMessageRequest>> mapListFromJson(
    dynamic json, {
    bool growable = false,
  }) {
    final map = <String, List<SendMessageRequest>>{};
    if (json is Map && json.isNotEmpty) {
      // ignore: parameter_assignments
      json = json.cast<String, dynamic>();
      for (final entry in json.entries) {
        map[entry.key] = SendMessageRequest.listFromJson(
          entry.value,
          growable: growable,
        );
      }
    }
    return map;
  }

  /// The list of required keys that must be present in a JSON.
  static const requiredKeys = <String>{
    'request_id',
    'content',
    'sms',
    'accepted_cost',
  };
}
