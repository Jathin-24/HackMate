import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../application/discovery_controller.dart';
import '../core/theme.dart';
import '../domain/discovery_event.dart';

class ExplorePage extends ConsumerStatefulWidget {
  const ExplorePage({super.key});
  @override
  ConsumerState<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends ConsumerState<ExplorePage> {
  final _search = TextEditingController();
  final _location = TextEditingController();
  final _eligibility = TextEditingController();
  final _teamSize = TextEditingController();
  final _technology = TextEditingController();
  final _deadline = TextEditingController();
  final _prize = TextEditingController();
  String _category = 'Any category';
  String _mode = 'any';
  int _page = 0;
  bool _searched = false;
  static const _categories = [
    'Any category',
    'AI / ML',
    'Web development',
    'Mobile apps',
    'Cybersecurity',
    'Blockchain',
    'Open innovation',
    'Student',
  ];
  @override
  void dispose() {
    _search.dispose();
    _location.dispose();
    _eligibility.dispose();
    _teamSize.dispose();
    _technology.dispose();
    _deadline.dispose();
    _prize.dispose();
    super.dispose();
  }

  DiscoveryQuery get _query => DiscoveryQuery(
    query: _search.text.trim(),
    category: _category == 'Any category' ? '' : _category,
    mode: _mode,
    location: _location.text.trim(),
    eligibility: _eligibility.text.trim(),
    teamSize: _teamSize.text.trim(),
    technology: _technology.text.trim(),
    deadline: _deadline.text.trim(),
    prize: _prize.text.trim(),
    page: _page,
  );
  void _runSearch() {
    if (_search.text.trim().length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter at least two characters to search.'),
        ),
      );
      return;
    }
    _page = 0;
    setState(() => _searched = true);
    ref.invalidate(discoverySearchProvider(_query));
  }

  void _quickSearch(String value) {
    _search.text = value;
    _page = 0;
    _runSearch();
  }

  @override
  Widget build(BuildContext context) {
    final result =
        _searched ? ref.watch(discoverySearchProvider(_query)) : null;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Explore hackathons'),
        actions: [
          IconButton(
            tooltip: 'My events',
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.home_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 28),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.lavender, AppTheme.pink],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Find your next big idea ✨',
                  style: Theme.of(
                    context,
                  ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Search the public web for hackathons. External listings are not organizer-verified.',
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _search,
                  onSubmitted: (_) => _runSearch(),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Try AI hackathons in India',
                    filled: true,
                    fillColor: Theme.of(context).colorScheme.surface,
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: IconButton(
                      onPressed: _runSearch,
                      icon: const Icon(Icons.arrow_forward_rounded),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Popular searches',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                [
                      'AI hackathons',
                      'Student hackathons',
                      'University hackathons',
                      'Online hackathons',
                      'India hackathons',
                    ]
                    .map(
                      (v) => ActionChip(
                        label: Text(v),
                        onPressed: () => _quickSearch(v),
                      ),
                    )
                    .toList(),
          ),
          const SizedBox(height: 18),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Filters', style: Theme.of(context).textTheme.titleMedium),
              TextButton.icon(
                onPressed: () {
                  setState(() {
                    _category = 'Any category';
                    _mode = 'any';
                    _location.clear();
                    _eligibility.clear();
                    _teamSize.clear();
                    _technology.clear();
                    _deadline.clear();
                    _prize.clear();
                    _page = 0;
                  });
                },
                icon: const Icon(Icons.refresh, size: 16),
                label: const Text('Clear'),
              ),
            ],
          ),
          DropdownButtonFormField<String>(
            initialValue: _category,
            decoration: const InputDecoration(
              labelText: 'Category',
              prefixIcon: Icon(Icons.category_outlined),
            ),
            items:
                _categories
                    .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                    .toList(),
            onChanged: (v) {
              setState(() {
                _category = v ?? 'Any category';
                _page = 0;
              });
            },
          ),
          const SizedBox(height: 10),
          DropdownButtonFormField<String>(
            initialValue: _mode,
            decoration: const InputDecoration(
              labelText: 'Format',
              prefixIcon: Icon(Icons.language),
            ),
            items: const [
              DropdownMenuItem(value: 'any', child: Text('Any format')),
              DropdownMenuItem(value: 'online', child: Text('Online')),
              DropdownMenuItem(
                value: 'offline',
                child: Text('Offline / in-person'),
              ),
              DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
            ],
            onChanged: (v) {
              setState(() {
                _mode = v ?? 'any';
                _page = 0;
              });
            },
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _location,
            decoration: const InputDecoration(
              labelText: 'Location (e.g. India, Hyderabad)',
              prefixIcon: Icon(Icons.place_outlined),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _eligibility,
            decoration: const InputDecoration(
              labelText: 'Eligibility (e.g. students, beginners)',
              prefixIcon: Icon(Icons.school_outlined),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _teamSize,
                  decoration: const InputDecoration(
                    labelText: 'Team size',
                    prefixIcon: Icon(Icons.groups_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _technology,
                  decoration: const InputDecoration(
                    labelText: 'Tech / domain',
                    prefixIcon: Icon(Icons.code),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _deadline,
                  decoration: const InputDecoration(
                    labelText: 'Deadline (e.g. Dec 2026)',
                    prefixIcon: Icon(Icons.event),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  controller: _prize,
                  decoration: const InputDecoration(
                    labelText: 'Prize (e.g. cash, grants)',
                    prefixIcon: Icon(Icons.card_giftcard),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _runSearch,
            icon: const Icon(Icons.travel_explore),
            label: const Text('Search public hackathons'),
          ),
          if (_searched) ...[
            const SizedBox(height: 20),
            result!.when(
              loading:
                  () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(28),
                      child: CircularProgressIndicator(),
                    ),
                  ),
              error:
                  (e, st) => _SearchError(
                    message: _friendlyError(e.toString()),
                    onRetry:
                        () => ref.invalidate(discoverySearchProvider(_query)),
                  ),
              data:
                  (page) => _Results(
                    page: page,
                    onImport: (event) => _preview(event),
                    onNext:
                        page.hasMore
                            ? () {
                              setState(() => _page++);
                            }
                            : null,
                    onPrevious:
                        _page > 0
                            ? () {
                              setState(() => _page--);
                            }
                            : null,
                  ),
            ),
          ],
        ],
      ),
    );
  }

  String _friendlyError(String value) {
    final m = value.replaceFirst('Exception: ', '');
    if (m.contains('limit')) return m;
    if (m.contains('Tavily')) {
      return 'Discovery is not configured yet. Add TAVILY_API_KEY to Supabase Edge Function secrets.';
    }
    return m;
  }

  void _preview(DiscoveryEvent event) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder:
          (sheetContext) => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    event.title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.public, size: 16),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          event.sourceDomain,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ),
                      const Chip(label: Text('External · unverified')),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    event.content.isEmpty
                        ? 'No summary was supplied by the source. Open the original listing for full details.'
                        : event.content,
                    maxLines: 7,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12),
                  TextButton.icon(
                    onPressed:
                        () => launchUrl(
                          Uri.parse(event.url),
                          mode: LaunchMode.externalApplication,
                        ),
                    icon: const Icon(Icons.open_in_new),
                    label: const Text('Open original source'),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () {
                        Navigator.pop(sheetContext);
                        context.push(
                          '/add',
                          extra: {
                            'url': event.url,
                            'text': '${event.title}\n\n${event.content}',
                            'external': true,
                          },
                        );
                      },
                      icon: const Icon(Icons.add_task),
                      label: const Text('Review with AI & import'),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _Results extends StatelessWidget {
  const _Results({
    required this.page,
    required this.onImport,
    required this.onNext,
    required this.onPrevious,
  });
  final DiscoveryPage page;
  final ValueChanged<DiscoveryEvent> onImport;
  final VoidCallback? onNext, onPrevious;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Text('Search results', style: Theme.of(context).textTheme.titleLarge),
          const Spacer(),
          if (page.cacheHit)
            const Chip(
              avatar: Icon(Icons.cached, size: 15),
              label: Text('Cached'),
            ),
        ],
      ),
      const SizedBox(height: 4),
      const Text(
        'Listings come from external websites. Confirm dates, eligibility and prizes on the organizer website.',
      ),
      const SizedBox(height: 10),
      if (page.items.isEmpty)
        const _NoResults()
      else
        ...page.items.map(
          (e) => _EventCard(event: e, onTap: () => onImport(e)),
        ),
      const SizedBox(height: 12),
      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Page ${page.page + 1}'),
          Row(
            children: [
              TextButton(onPressed: onPrevious, child: const Text('Previous')),
              const SizedBox(width: 6),
              FilledButton.tonal(onPressed: onNext, child: const Text('Next')),
            ],
          ),
        ],
      ),
    ],
  );
}

class _EventCard extends StatelessWidget {
  const _EventCard({required this.event, required this.onTap});
  final DiscoveryEvent event;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 76,
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppTheme.lavender, AppTheme.pink],
            ),
          ),
          child: Row(
            children: [
              const Icon(Icons.emoji_events_outlined, size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                event.sourceDomain,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (event.content.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  event.content,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                children: [
                  const Chip(label: Text('Externally discovered')),
                  const Chip(label: Text('Registration: verify at source')),
                  if (event.publishedDate != null)
                    Chip(
                      label: Text(
                        'Indexed ${event.publishedDate!.toLocal().toString().split(' ').first}',
                      ),
                    ),
                ],
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: onTap,
                  icon: const Icon(Icons.add_circle_outline),
                  label: const Text('Preview & import'),
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _SearchError extends StatelessWidget {
  const _SearchError({required this.message, required this.onRetry});
  final String message;
  final VoidCallback onRetry;
  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_outlined, size: 36),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
          TextButton(onPressed: onRetry, child: const Text('Try again')),
        ],
      ),
    ),
  );
}

class _NoResults extends StatelessWidget {
  const _NoResults();
  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Column(
      children: [
        Icon(Icons.search_off, size: 42),
        SizedBox(height: 8),
        Text(
          'No matching listings found. Try a broader search or another category.',
        ),
      ],
    ),
  );
}
