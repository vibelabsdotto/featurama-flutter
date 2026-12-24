import 'dart:convert';

/// Service that delivers push notifications to a device token.
enum FeaturamaPushProvider {
  /// Firebase Cloud Messaging.
  fcm,

  /// Apple Push Notification service.
  apns,
}

/// Apple environment a device token was issued for.
enum FeaturamaPushEnvironment {
  /// App Store and TestFlight builds.
  production,

  /// Builds started from Xcode or `flutter run`.
  sandbox,
}

/// A device token your app received from its push library.
class FeaturamaPushToken {
  /// A Firebase Cloud Messaging registration token or installation ID.
  const FeaturamaPushToken.fcm(this.token)
    : provider = FeaturamaPushProvider.fcm,
      environment = null;

  /// A hexadecimal APNs device token.
  ///
  /// The [environment] defaults to production in release builds and to sandbox
  /// otherwise.
  const FeaturamaPushToken.apns(
    this.token, {
    FeaturamaPushEnvironment this.environment =
        const bool.fromEnvironment('dart.vm.product')
        ? FeaturamaPushEnvironment.production
        : FeaturamaPushEnvironment.sandbox,
  }) : provider = FeaturamaPushProvider.apns;

  /// The token value.
  final String token;

  /// The service that issued the token.
  final FeaturamaPushProvider provider;

  /// The APNs environment. Null for other providers.
  final FeaturamaPushEnvironment? environment;
}

/// Reason for a Featurama push notification.
enum FeaturamaNotificationType {
  /// The developer replied in the support chat.
  supportReply('support_reply'),

  /// The status of a feature request changed.
  requestStatus('request_status'),

  /// The developer commented on a feature request.
  requestComment('request_comment');

  const FeaturamaNotificationType(this.value);

  /// The string value used in the notification payload.
  final String value;
}

/// The Featurama part of a push notification.
class FeaturamaNotification {
  /// Creates a new [FeaturamaNotification].
  const FeaturamaNotification({
    required this.type,
    this.conversationId,
    this.requestId,
    this.status,
  });

  /// Reads the data payload of a notification, for example `message.data` of
  /// `firebase_messaging`.
  ///
  /// Returns null when Featurama did not send the notification.
  static FeaturamaNotification? tryParse(Map<String, dynamic> data) {
    Object? payload = data['featurama'];
    if (payload is String) {
      // FCM data values are always strings.
      try {
        payload = jsonDecode(payload);
      } on FormatException {
        return null;
      }
    }
    if (payload is! Map) return null;
    for (final type in FeaturamaNotificationType.values) {
      if (type.value == payload['type']) {
        return FeaturamaNotification(
          type: type,
          conversationId: payload['conversationId']?.toString(),
          requestId: payload['requestId']?.toString(),
          status: payload['status']?.toString(),
        );
      }
    }
    return null;
  }

  /// Why the notification was sent.
  final FeaturamaNotificationType type;

  /// The support conversation, for [FeaturamaNotificationType.supportReply].
  final String? conversationId;

  /// The feature request, for the other types.
  final String? requestId;

  /// The new request status, for [FeaturamaNotificationType.requestStatus].
  final String? status;
}
