/// Optional store links from the project configuration.
class ReviewLinksConfig {
  /// Creates a new [ReviewLinksConfig].
  const ReviewLinksConfig({this.appStoreUrl, this.playStoreUrl});

  /// Creates a [ReviewLinksConfig] from a JSON map.
  factory ReviewLinksConfig.fromJson(Map<String, dynamic> json) {
    return ReviewLinksConfig(
      appStoreUrl: json['appStoreUrl'] is String
          ? json['appStoreUrl'] as String
          : null,
      playStoreUrl: json['playStoreUrl'] is String
          ? json['playStoreUrl'] as String
          : null,
    );
  }

  /// App Store page of the app.
  final String? appStoreUrl;

  /// Google Play page of the app.
  final String? playStoreUrl;
}
