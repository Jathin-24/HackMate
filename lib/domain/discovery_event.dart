class DiscoveryEvent {
  const DiscoveryEvent({required this.title, required this.url, required this.content,
    required this.sourceDomain, this.score = 0, this.publishedDate});
  final String title;
  final String url;
  final String content;
  final String sourceDomain;
  final double score;
  final DateTime? publishedDate;

  factory DiscoveryEvent.fromMap(Map<String, dynamic> map) => DiscoveryEvent(
    title: map['title']?.toString() ?? 'Untitled event',
    url: map['url']?.toString() ?? '',
    content: map['content']?.toString() ?? '',
    sourceDomain: map['source_domain']?.toString() ?? Uri.tryParse(map['url']?.toString() ?? '')?.host ?? '',
    score: (map['score'] as num?)?.toDouble() ?? 0,
    publishedDate: DateTime.tryParse(map['published_date']?.toString() ?? '')?.toLocal(),
  );
}

class DiscoveryPage {
  const DiscoveryPage({required this.items, required this.page, required this.hasMore, required this.cacheHit});
  final List<DiscoveryEvent> items;
  final int page;
  final bool hasMore;
  final bool cacheHit;
  factory DiscoveryPage.fromMap(Map<String, dynamic> map) => DiscoveryPage(
    items: (map['items'] as List? ?? const []).whereType<Map>().map((e) => DiscoveryEvent.fromMap(Map<String, dynamic>.from(e))).toList(),
    page: (map['page'] as num?)?.toInt() ?? 0,
    hasMore: map['has_more'] == true,
    cacheHit: map['cache_hit'] == true,
  );
}
