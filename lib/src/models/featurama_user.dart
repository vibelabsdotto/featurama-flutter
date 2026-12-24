/// A field of [FeaturamaUser] that can be cleared.
enum FeaturamaUserField {
  /// Resets the paying status to unknown.
  isPaying,

  /// Removes the plan name.
  plan,

  /// Removes the customer ID.
  customerId,

  /// Removes the name.
  name,

  /// Removes the email address.
  email,

  /// Removes all attributes.
  attributes,
}

/// What the developer sees about the person using the app.
class FeaturamaUser {
  /// Creates a new [FeaturamaUser].
  const FeaturamaUser({
    required this.identifier,
    this.isPaying,
    this.plan,
    this.customerId,
    this.name,
    this.email,
    this.attributes = const {},
  });

  /// Creates a [FeaturamaUser] from a JSON map.
  factory FeaturamaUser.fromJson(Map<String, dynamic> json) => FeaturamaUser(
    identifier: json['identifier'] as String,
    isPaying: json['isPaying'] as bool?,
    plan: json['plan'] as String?,
    customerId: json['customerId'] as String?,
    name: json['name'] as String?,
    email: json['email'] as String?,
    attributes: json['attributes'] as Map<String, dynamic>? ?? const {},
  );

  /// The user ID of your app, or the anonymous device identifier.
  final String identifier;

  /// Whether the user pays. Null means unknown.
  final bool? isPaying;

  /// Name of the plan, for example `pro_yearly`.
  final String? plan;

  /// Customer ID at RevenueCat, Superwall, Adapty or Stripe.
  final String? customerId;

  /// Name of the user.
  final String? name;

  /// Email address, used for replies when no push notification arrives.
  final String? email;

  /// Additional flat key/value data.
  final Map<String, dynamic> attributes;
}
