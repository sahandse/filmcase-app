/// One approved user comment from the title comments API.
class MediaComment {
  const MediaComment({
    required this.authorName,
    this.rating,
    required this.body,
    this.createdAt,
  });

  final String authorName;
  final int? rating;
  final String body;
  final DateTime? createdAt;

  factory MediaComment.fromJson(Map<String, dynamic> json) => MediaComment(
        authorName: (json['author_name'] ?? json['authorName'] ?? '').toString().trim(),
        rating: int.tryParse((json['rating'] ?? '').toString()),
        body: (json['body'] ?? json['text'] ?? '').toString().trim(),
        createdAt: DateTime.tryParse((json['created_at'] ?? json['createdAt'] ?? '').toString()),
      );

  static List<MediaComment> parse(dynamic raw) {
    if (raw is! List) return const [];
    final out = <MediaComment>[];
    for (final item in raw) {
      if (item is! Map) continue;
      final comment = MediaComment.fromJson(Map<String, dynamic>.from(item));
      if (comment.body.isEmpty) continue;
      out.add(comment);
    }
    return out;
  }
}
