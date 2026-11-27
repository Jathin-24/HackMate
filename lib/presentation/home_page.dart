import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../application/providers.dart';
import '../core/share_intent_service.dart';
import '../core/theme.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  StreamSubscription<String>? _shareSub;

  @override
  void initState() {
    super.initState();
    _shareSub = ShareIntentService.instance.stream.listen(_handleShare);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final pending = ShareIntentService.instance.takePending();
      if (pending != null) _handleShare(pending);
    });
  }

  void _handleShare(String value) {
    if (!mounted) return;
    final uri = Uri.tryParse(value);
    final isUrl =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    context.push(
      '/add',
      extra: {
        'url': isUrl ? value : '',
        'text': isUrl ? '' : value,
        'external': isUrl,
      },
    );
  }

  @override
  void dispose() {
    _shareSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final data = ref.watch(hackathonsProvider);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hey, builder 👋'),
        actions: [
          IconButton(
            tooltip: 'Explore hackathons',
            onPressed: () => context.push('/explore'),
            icon: const Icon(Icons.travel_explore),
          ),
          IconButton(
            tooltip: 'Account',
            onPressed: () => context.push('/profile'),
            icon: const Icon(Icons.account_circle_outlined),
          ),
          IconButton(
            tooltip: 'History',
            onPressed: () => context.push('/history'),
            icon: const Icon(Icons.history),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () => context.push('/settings'),
            icon: const Icon(Icons.settings_outlined),
          ),
          IconButton(
            tooltip: 'Sign out',
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add hackathon'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(hackathonsProvider);
          await ref.read(hackathonsProvider.future);
          ref.invalidate(allTasksProvider);
        },
        child: data.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error:
              (error, stackTrace) => ListView(
                children: [
                  const SizedBox(height: 100),
                  const Icon(Icons.cloud_off, size: 48),
                  const Center(child: Text('Could not load your workspace.')),
                  Center(
                    child: TextButton(
                      onPressed: () => ref.invalidate(hackathonsProvider),
                      child: const Text('Try again'),
                    ),
                  ),
                ],
              ),
          data: (items) {
            final active =
                items
                    .where((hackathon) => hackathon.status == 'active')
                    .toList();
            final overall =
                active.isEmpty
                    ? 0.0
                    : active
                            .map((hackathon) => hackathon.progress)
                            .reduce((first, second) => first + second) /
                        active.length;
            final upcoming =
                active
                    .where(
                      (hackathon) =>
                          hackathon.registrationDeadline != null &&
                          hackathon.registrationDeadline!.isAfter(
                            DateTime.now(),
                          ),
                    )
                    .toList()
                  ..sort(
                    (first, second) => first.registrationDeadline!.compareTo(
                      second.registrationDeadline!,
                    ),
                  );

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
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
                        'Make room for great ideas.',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${active.length} active hackathon${active.length == 1 ? '' : 's'} in your orbit',
                      ),
                      const SizedBox(height: 10),
                      Text('Overall progress · ${(overall * 100).round()}%'),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: overall.clamp(0, 1).toDouble(),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          _Metric(label: 'Active', value: '${active.length}'),
                          _Metric(
                            label: 'Upcoming',
                            value: '${upcoming.length}',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                const _TaskSummary(),
                const SizedBox(height: 24),
                Text(
                  'Upcoming deadlines',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 10),
                if (upcoming.isEmpty)
                  const _Empty(
                    text:
                        'No upcoming registration deadlines. Add an event to get started!',
                  )
                else
                  ...upcoming
                      .take(3)
                      .map(
                        (hackathon) => _DeadlineCard(
                          name: hackathon.name,
                          date: hackathon.registrationDeadline!,
                        ),
                      ),
                const SizedBox(height: 22),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Your hackathons',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    Text('${items.length} total'),
                  ],
                ),
                const SizedBox(height: 10),
                if (items.isEmpty)
                  const _Empty(
                    text: 'Your next hackathon workspace will appear here.',
                  ),
                ...items.map(
                  (hackathon) => Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(14),
                      leading: const CircleAvatar(
                        backgroundColor: AppTheme.mint,
                        child: Icon(Icons.emoji_events_outlined),
                      ),
                      title: Text(
                        hackathon.name,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hackathon.organizer ?? 'Organizer not specified',
                          ),
                          const SizedBox(height: 8),
                          LinearProgressIndicator(
                            value: hackathon.progress.clamp(0, 1).toDouble(),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          Text(
                            '${(hackathon.progress * 100).round()}% tasks complete',
                          ),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/hackathon/${hackathon.id}'),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TaskSummary extends ConsumerWidget {
  const _TaskSummary();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(allTasksProvider);
    return data.when(
      loading: () => const LinearProgressIndicator(),
      error: (error, stackTrace) => const Text('Task summary unavailable.'),
      data: (tasks) {
        final pending = tasks.where((task) => !task.isDone).toList();
        final overdue =
            pending
                .where(
                  (task) =>
                      task.dueAt != null &&
                      task.dueAt!.isBefore(DateTime.now()),
                )
                .toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _Metric(label: 'Pending tasks', value: '${pending.length}'),
                _Metric(label: 'Overdue', value: '${overdue.length}'),
              ],
            ),
            if (overdue.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                'Needs attention',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              ...overdue
                  .take(3)
                  .map(
                    (task) => ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(
                        Icons.warning_amber_rounded,
                        color: Colors.deepOrange,
                      ),
                      title: Text(task.title),
                      subtitle: Text(
                        DateFormat.yMMMd().format(task.dueAt!.toLocal()),
                      ),
                    ),
                  ),
            ],
          ],
        );
      },
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        Text(label),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  const _Empty({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: AppTheme.mint.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(20),
    ),
    child: Text(text, textAlign: TextAlign.center),
  );
}

class _DeadlineCard extends StatelessWidget {
  const _DeadlineCard({required this.name, required this.date});

  final String name;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final remaining = date.difference(DateTime.now());
    final countdown =
        remaining.inDays > 0
            ? 'Closes in ${remaining.inDays} days'
            : remaining.inHours > 0
            ? 'Closes in ${remaining.inHours} hours'
            : 'Closes soon';
    return Card(
      child: ListTile(
        leading: const Icon(Icons.event, color: Color(0xFF8872D8)),
        title: Text(name),
        subtitle: Text(
          '${DateFormat('EEE, d MMM yyyy').format(date)} • $countdown',
        ),
      ),
    );
  }
}
