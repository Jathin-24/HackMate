import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/repository.dart';
import '../domain/models.dart';
final supabaseProvider=Provider<SupabaseClient>((ref)=>Supabase.instance.client);
final repositoryProvider=Provider<HackathonRepository>((ref)=>HackathonRepository(ref.watch(supabaseProvider)));
final hackathonsProvider=FutureProvider<List<Hackathon>>((ref)=>ref.watch(repositoryProvider).listHackathons());
final tasksProvider=FutureProvider.family<List<HackTask>,String>((ref,id)=>ref.watch(repositoryProvider).tasks(id));
final allTasksProvider=FutureProvider<List<HackTask>>((ref)=>ref.watch(repositoryProvider).allTasks());
final resourcesProvider=FutureProvider.family<List<HackResource>,String>((ref,id)=>ref.watch(repositoryProvider).resources(id));

final notesProvider=FutureProvider.family<List<HackNote>,String>((ref,id)=>ref.watch(repositoryProvider).notes(id));
