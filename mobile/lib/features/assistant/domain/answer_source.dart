class AnswerSource {
  const AnswerSource({
    required this.articleNumber,
    required this.articleId,
    required this.title,
    required this.section,
    this.chapter,
    required this.excerpt,
    this.relevanceScore,
  });

  final int articleNumber;
  final String articleId;
  final String title;
  final String section;
  final String? chapter;
  final String excerpt;
  final double? relevanceScore;

  factory AnswerSource.fromJson(Map<String, dynamic> json) {
    final articleNumber = json['article_number'];
    if (articleNumber is! int) {
      throw const FormatException('Invalid or missing article_number');
    }

    return AnswerSource(
      articleNumber: articleNumber,
      articleId: (json['article_id'] as String?) ?? '',
      title: (json['title'] as String?) ?? '$articleNumber-modda.',
      section: (json['section'] as String?) ?? '',
      chapter: json['chapter'] as String?,
      excerpt: (json['excerpt'] as String?) ?? '',
      relevanceScore: (json['relevance_score'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() => {
    'article_number': articleNumber,
    'article_id': articleId,
    'title': title,
    'section': section,
    if (chapter != null) 'chapter': chapter,
    'excerpt': excerpt,
    if (relevanceScore != null) 'relevance_score': relevanceScore,
  };
}
