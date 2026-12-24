/// An image attached to a support message or a feature request.
class FeaturamaAttachment {
  /// Creates a new [FeaturamaAttachment].
  const FeaturamaAttachment({
    required this.id,
    required this.contentType,
    required this.sizeBytes,
    required this.url,
    this.width,
    this.height,
    this.urlExpiresAt,
  });

  /// Creates a [FeaturamaAttachment] from a JSON map.
  factory FeaturamaAttachment.fromJson(Map<String, dynamic> json) =>
      FeaturamaAttachment(
        id: json['id'] as String,
        contentType: json['contentType'] as String? ?? 'image/jpeg',
        sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
        width: (json['width'] as num?)?.toInt(),
        height: (json['height'] as num?)?.toInt(),
        url: json['url'] as String,
        urlExpiresAt: DateTime.tryParse(json['urlExpiresAt'] as String? ?? ''),
      );

  /// Parses an optional list. Older backends omit the field.
  static List<FeaturamaAttachment> listFromJson(Object? json) => [
    if (json is List)
      for (final item in json)
        if (item is Map<String, dynamic>) FeaturamaAttachment.fromJson(item),
  ];

  /// Unique identifier of the attachment.
  final String id;

  /// MIME type, for example `image/jpeg`.
  final String contentType;

  /// Size of the file in bytes.
  final int sizeBytes;

  /// Width in pixels, if known.
  final int? width;

  /// Height in pixels, if known.
  final int? height;

  /// Signed download URL. It expires, so never persist it.
  final String url;

  /// When [url] stops working.
  final DateTime? urlExpiresAt;

  /// Converts this [FeaturamaAttachment] to a JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'contentType': contentType,
    'sizeBytes': sizeBytes,
    'width': width,
    'height': height,
    'url': url,
    'urlExpiresAt': urlExpiresAt?.toIso8601String(),
  };
}
