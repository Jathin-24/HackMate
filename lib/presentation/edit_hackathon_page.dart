import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../application/providers.dart';
import '../domain/models.dart';

class EditHackathonPage extends ConsumerWidget {
  const EditHackathonPage({super.key, required this.id});
  final String id;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final data = ref.watch(hackathonsProvider);
    return data.when(
      loading:
          () =>
              const Scaffold(body: Center(child: CircularProgressIndicator())),
      error:
          (e, s) => const Scaffold(
            body: Center(child: Text('Could not load event.')),
          ),
      data: (items) {
        final found = items.where((h) => h.id == id).toList();
        if (found.isEmpty) {
          return const Scaffold(body: Center(child: Text('Event not found.')));
        }
        return _EditForm(hackathon: found.first);
      },
    );
  }
}

class _EditForm extends ConsumerStatefulWidget {
  const _EditForm({required this.hackathon});
  final Hackathon hackathon;
  @override
  ConsumerState<_EditForm> createState() => _EditFormState();
}

class _EditFormState extends ConsumerState<_EditForm> {
  late final TextEditingController name,
      organizer,
      description,
      url,
      eligibility,
      teamSize,
      prizes,
      location,
      technology,
      category;
  late DateTime? deadline, start, end;
  String? mode;
  bool saving = false;
  @override
  void initState() {
    super.initState();
    final hackathon = widget.hackathon;
    name = TextEditingController(text: hackathon.name);
    organizer = TextEditingController(text: hackathon.organizer ?? '');
    description = TextEditingController(text: hackathon.description ?? '');
    url = TextEditingController(text: hackathon.sourceUrl ?? '');
    eligibility = TextEditingController(text: hackathon.eligibility ?? '');
    teamSize = TextEditingController(text: hackathon.teamSize ?? '');
    prizes = TextEditingController(text: hackathon.prizes ?? '');
    location = TextEditingController(text: hackathon.location ?? '');
    technology = TextEditingController(text: hackathon.technology ?? '');
    category = TextEditingController(text: hackathon.category ?? '');
    deadline = hackathon.registrationDeadline;
    start = hackathon.startDate;
    end = hackathon.endDate;
    mode = hackathon.eventMode;
  }

  @override
  void dispose() {
    for (final c in [
      name,
      organizer,
      description,
      url,
      eligibility,
      teamSize,
      prizes,
      location,
      technology,
      category,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> pick(String field) async {
    final current =
        field == 'deadline'
            ? deadline
            : field == 'start'
            ? start
            : end;
    final date = await showDatePicker(
      context: context,
      firstDate: DateTime.now().subtract(const Duration(days: 3650)),
      lastDate: DateTime.now().add(const Duration(days: 3650)),
      initialDate: current ?? DateTime.now(),
    );
    if (date != null) {
      setState(() {
        final value = DateTime(date.year, date.month, date.day);
        if (field == 'deadline') deadline = value;
        if (field == 'start') start = value;
        if (field == 'end') end = value;
      });
    }
  }

  Future<void> save() async {
    final source = url.text.trim();
    final sourceUri = source.isEmpty ? null : Uri.tryParse(source);
    if (source.isNotEmpty &&
        (sourceUri == null ||
            (sourceUri.scheme != 'https' && sourceUri.scheme != 'http') ||
            sourceUri.host.isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid HTTP or HTTPS source URL.'),
        ),
      );
      return;
    }
    if (name.text.trim().isEmpty) return;
    setState(() => saving = true);
    try {
      await ref.read(repositoryProvider).updateHackathon(widget.hackathon.id, {
        'name': name.text.trim(),
        'organizer': _v(organizer),
        'description': _v(description),
        'source_url': _v(url),
        'eligibility': _v(eligibility),
        'team_size': _v(teamSize),
        'prizes': _v(prizes),
        'location': _v(location),
        'technology': _v(technology),
        'category': _v(category),
        'event_mode': mode,
        'registration_deadline': deadline?.toUtc().toIso8601String(),
        'start_date': start?.toUtc().toIso8601String(),
        'end_date': end?.toUtc().toIso8601String(),
      });
      ref.invalidate(hackathonsProvider);
      if (mounted) context.pop();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not update event.')),
        );
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  String? _v(TextEditingController c) =>
      c.text.trim().isEmpty ? null : c.text.trim();
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Edit hackathon')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: name,
          decoration: const InputDecoration(labelText: 'Hackathon name *'),
        ),
        TextField(
          controller: organizer,
          decoration: const InputDecoration(labelText: 'Organizer'),
        ),
        TextField(
          controller: description,
          minLines: 3,
          maxLines: 6,
          decoration: const InputDecoration(labelText: 'Description'),
        ),
        TextField(
          controller: url,
          decoration: const InputDecoration(labelText: 'Source URL'),
        ),
        TextField(
          controller: eligibility,
          decoration: const InputDecoration(labelText: 'Eligibility'),
        ),
        TextField(
          controller: teamSize,
          decoration: const InputDecoration(labelText: 'Team size'),
        ),
        TextField(
          controller: prizes,
          decoration: const InputDecoration(labelText: 'Prizes'),
        ),
        TextField(
          controller: location,
          decoration: const InputDecoration(labelText: 'Location'),
        ),
        TextField(
          controller: technology,
          decoration: const InputDecoration(labelText: 'Technology / domain'),
        ),
        TextField(
          controller: category,
          decoration: const InputDecoration(labelText: 'Category / theme'),
        ),
        DropdownButtonFormField<String>(
          initialValue: mode,
          decoration: const InputDecoration(labelText: 'Event format'),
          hint: const Text('Not specified'),
          items: const [
            DropdownMenuItem(value: 'online', child: Text('Online')),
            DropdownMenuItem(value: 'offline', child: Text('Offline')),
            DropdownMenuItem(value: 'hybrid', child: Text('Hybrid')),
          ],
          onChanged: (v) => setState(() => mode = v),
        ),
        _DateField(
          label: 'Registration deadline',
          value: deadline,
          onTap: () => pick('deadline'),
        ),
        _DateField(
          label: 'Event start',
          value: start,
          onTap: () => pick('start'),
        ),
        _DateField(label: 'Event end', value: end, onTap: () => pick('end')),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: saving ? null : save,
          child: Text(saving ? 'Saving…' : 'Save changes'),
        ),
      ],
    ),
  );
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
  });
  final String label;
  final DateTime? value;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    title: Text(label),
    subtitle: Text(
      value == null ? 'Not set' : DateFormat.yMMMd().format(value!),
    ),
    trailing: const Icon(Icons.calendar_month),
    onTap: onTap,
  );
}
