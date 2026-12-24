import 'review_links_config.dart';

/// Project settings that control the feedback screen and the support chat.
class ProjectConfig {
  /// Creates a new [ProjectConfig].
  const ProjectConfig({
    required this.branding,
    required this.emailCollection,
    this.reviewLinks = const ReviewLinksConfig(),
    this.support = const SupportConfig(),
    this.uploads = const UploadsConfig(),
  });

  /// Creates a [ProjectConfig] from a JSON map.
  factory ProjectConfig.fromJson(Map<String, dynamic> json) {
    return ProjectConfig(
      branding: BrandingConfig.fromJson(
        json['branding'] as Map<String, dynamic>,
      ),
      emailCollection: json['emailCollection'] as String? ?? 'none',
      reviewLinks: json['reviewLinks'] is Map<String, dynamic>
          ? ReviewLinksConfig.fromJson(
              json['reviewLinks'] as Map<String, dynamic>,
            )
          : const ReviewLinksConfig(),
      support: json['support'] is Map<String, dynamic>
          ? SupportConfig.fromJson(json['support'] as Map<String, dynamic>)
          : const SupportConfig(),
      uploads: json['uploads'] is Map<String, dynamic>
          ? UploadsConfig.fromJson(json['uploads'] as Map<String, dynamic>)
          : const UploadsConfig(),
    );
  }

  /// Branding settings.
  final BrandingConfig branding;

  /// Email policy for new requests: `none`, `optional` or `required`.
  final String emailCollection;

  /// Store links for the review card.
  final ReviewLinksConfig reviewLinks;

  /// Support chat settings. Disabled when the backend does not know the chat.
  final SupportConfig support;

  /// Image upload settings. Disabled when the backend has no storage.
  final UploadsConfig uploads;
}

/// Branding settings of a project.
class BrandingConfig {
  /// Creates a new [BrandingConfig].
  const BrandingConfig({required this.showBranding});

  /// Creates a [BrandingConfig] from a JSON map.
  factory BrandingConfig.fromJson(Map<String, dynamic> json) {
    return BrandingConfig(showBranding: json['showBranding'] as bool? ?? true);
  }

  /// Whether the "Powered by Featurama" badge is shown.
  final bool showBranding;
}

/// Support chat settings of a project.
class SupportConfig {
  /// Creates a new [SupportConfig].
  const SupportConfig({this.enabled = false});

  /// Creates a [SupportConfig] from a JSON map.
  factory SupportConfig.fromJson(Map<String, dynamic> json) =>
      SupportConfig(enabled: json['enabled'] == true);

  /// Whether users can write to the developer.
  final bool enabled;
}

/// Image upload settings of a project.
class UploadsConfig {
  /// Creates a new [UploadsConfig].
  const UploadsConfig({
    this.enabled = false,
    this.maxBytes = 10485760,
    this.maxPerMessage = 5,
    this.contentTypes = const ['image/jpeg', 'image/gif'],
  });

  /// Creates an [UploadsConfig] from a JSON map.
  factory UploadsConfig.fromJson(Map<String, dynamic> json) {
    const defaults = UploadsConfig();
    return UploadsConfig(
      enabled: json['enabled'] == true,
      maxBytes: (json['maxBytes'] as num?)?.toInt() ?? defaults.maxBytes,
      maxPerMessage:
          (json['maxPerMessage'] as num?)?.toInt() ?? defaults.maxPerMessage,
      contentTypes: json['contentTypes'] is List
          ? (json['contentTypes'] as List).whereType<String>().toList()
          : defaults.contentTypes,
    );
  }

  /// Whether images can be attached.
  final bool enabled;

  /// Largest accepted file in bytes.
  final int maxBytes;

  /// Most images per message or request.
  final int maxPerMessage;

  /// Accepted MIME types.
  final List<String> contentTypes;
}
