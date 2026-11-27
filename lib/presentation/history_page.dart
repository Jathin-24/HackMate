import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../application/providers.dart';

class HistoryPage extends ConsumerWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(hackathonsProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Hackathon history')),
      body: data.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error:
            (error, stackTrace) =>
                const Center(child: Text('Could not load history.')),
        data: (items) {
          final history =
              items.where((item) => item.status != 'active').toList();
          if (history.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(28),
                child: Text(
                  'Completed and abandoned hackathons will appear here.',
                ),
              ),
            );
          }
          return ListView(
            padding: const EdgeInsets.all(16),
            children:
                history.map((hackathon) {
                  return Card(
                    child: ListTile(
                      leading: CircleAvatar(
                        child: Icon(
                          hackathon.status == 'completed'
                              ? Icons.emoji_events_outlined
                              : Icons.archive_outlined,
                        ),
                      ),
                      title: Text(hackathon.name),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            hackathon.status == 'completed'
                                ? 'Completed'
                                : 'Abandoned',
                          ),
                          if (hackathon.achievement?.isNotEmpty == true)
                            Text(hackathon.achievement!),
                          if (hackathon.projectUrl?.isNotEmpty == true)
                            Text('Project: ${hackathon.projectUrl}'),
                        ],
                      ),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('/hackathon/${hackathon.id}'),
                      onLongPress:
                          hackathon.projectUrl == null
                              ? null
                              : () => launchUrl(
                                Uri.parse(hackathon.projectUrl!),
                                mode: LaunchMode.externalApplication,
                              ),
                    ),
                  );
                }).toList(),
          );
        },
      ),
    );
  }
}
