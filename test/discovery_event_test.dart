import 'package:flutter_test/flutter_test.dart';
import 'package:hackmate/domain/discovery_event.dart';

void main() {
  group('DiscoveryEvent', () {
    test('maps normalized provider results without inventing optional data', () {
      final event = DiscoveryEvent.fromMap({
        'title': 'Student AI Hackathon',
        'url': 'https://events.example.org/hackathon',
        'content': 'Build useful AI applications.',
        'source_domain': 'events.example.org',
        'score': 0.92,
      });
      expect(event.title, 'Student AI Hackathon');
      expect(event.sourceDomain, 'events.example.org');
      expect(event.publishedDate, isNull);
      expect(event.score, 0.92);
    });

    test('uses safe defaults for incomplete provider fields', () {
      final event = DiscoveryEvent.fromMap({'url': 'https://example.org'});
      expect(event.title, 'Untitled event');
      expect(event.content, isEmpty);
      expect(event.sourceDomain, 'example.org');
    });
  });

  test('DiscoveryPage parses page and pagination metadata', () {
    final page = DiscoveryPage.fromMap({
      'items': [{'title': 'Hackathon', 'url': 'https://example.org', 'content': 'Build'}],
      'page': 1,
      'has_more': true,
      'cache_hit': true,
    });
    expect(page.items, hasLength(1));
    expect(page.page, 1);
    expect(page.hasMore, isTrue);
    expect(page.cacheHit, isTrue);
  });
}
