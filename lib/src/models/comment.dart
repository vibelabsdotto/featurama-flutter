/// A discussion comment on a feature request.
class Comment {
  /// Creates a new [Comment].
  const Comment({
    required this.id,
    required this.featureRequestId,
    required this.content,
    required this.authorIdentifier,
    required this.authorRole,
    required this.voteCount,
    required this.createdAt,
    this.authorName,
  });

  /// Creates a [Comment] from a JSON map.
  factory Comment.fromJson(Map<String, dynamic> json) => Comment(
    id: json['id'] as String,
    featureRequestId: json['featureRequestId'] as String,
    content: json['content'] as String,
    authorIdentifier: json['authorIdentifier'] as String? ?? '',
    authorName: json['authorName'] as String?,
    authorRole: json['authorRole'] as String? ?? 'user',
    voteCount: json['voteCount'] as int? ?? 0,
    createdAt: DateTime.parse(json['createdAt'] as String),
  );

  /// Unique identifier of the comment.
  final String id;

  /// The request this comment belongs to.
  final String featureRequestId;

  /// Comment text.
  final String content;

  /// The public API may anonymize this value; do not use it for authorization.
  final String authorIdentifier;

  /// Display name of the author, if any.
  final String? authorName;

  /// `developer` for the team, otherwise `user`.
  final String authorRole;

  /// Number of votes this comment received.
  final int voteCount;

  /// Time the comment was created.
  final DateTime createdAt;

  /// Converts this [Comment] to a JSON map.
  Map<String, dynamic> toJson() => {
    'id': id,
    'featureRequestId': featureRequestId,
    'content': content,
    'authorIdentifier': authorIdentifier,
    'authorName': authorName,
    'authorRole': authorRole,
    'voteCount': voteCount,
    'createdAt': createdAt.toIso8601String(),
  };
}
