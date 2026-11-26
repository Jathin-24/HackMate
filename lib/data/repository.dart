import 'package:supabase_flutter/supabase_flutter.dart';
import '../domain/models.dart';
import '../domain/discovery_event.dart';

class HackathonRepository {
  HackathonRepository(this.client);
  final SupabaseClient client;
  Future<DiscoveryPage> searchEvents({required String query, required String category, required String mode, required String location, required String eligibility, required String teamSize, required String technology, required String deadline, required String prize, required int page}) async {
    final response = await client.functions.invoke('search-events', body: {
      'query': query, 'category': category, 'mode': mode, 'location': location,
      'eligibility': eligibility, 'team_size': teamSize, 'technology': technology, 'deadline': deadline, 'prize': prize, 'page': page,
    });
    if (response.status != 200 || response.data is! Map) {
      final message = response.data is Map ? (response.data['error']?.toString() ?? 'Search failed') : 'Search failed';
      throw Exception(message);
    }
    return DiscoveryPage.fromMap(Map<String, dynamic>.from(response.data as Map));
  }
  Future<List<Hackathon>> listHackathons() async {
    final rows = await client.from('hackathons').select().order('created_at', ascending: false);
    final result=<Hackathon>[];
    for (final row in rows) {
      final tasks = await client.from('tasks').select('is_done').eq('hackathon_id', row['id']);
      final total = tasks.length;
      final done = tasks.where((t)=>t['is_done']==true).length;
      result.add(Hackathon.fromMap({...row, 'progress': total == 0 ? 0 : done/total}));
    }
    return result;
  }
  Future<Hackathon> createHackathon(Map<String,dynamic> values) async {
    final row = await client.from('hackathons').insert(values).select().single();
    return Hackathon.fromMap(row);
  }
  Future<void> updateHackathon(String id, Map<String,dynamic> values) async => client.from('hackathons').update(values).eq('id',id);
  Future<void> deleteHackathon(String id) async => client.from('hackathons').delete().eq('id',id);
  Future<List<HackTask>> allTasks() async { final rows=await client.from('tasks').select().order('due_at'); return rows.map<HackTask>((r)=>HackTask.fromMap(r)).toList(); }
  Future<List<HackTask>> tasks(String id) async { final rows=await client.from('tasks').select().eq('hackathon_id',id).order('created_at'); return rows.map<HackTask>((r)=>HackTask.fromMap(r)).toList(); }
  Future<HackTask> addTask(Map<String,dynamic> values) async => HackTask.fromMap(await client.from('tasks').insert(values).select().single());
  Future<void> updateTask(String id, Map<String,dynamic> values) async => client.from('tasks').update(values).eq('id',id);
  Future<void> deleteTask(String id) async => client.from('tasks').delete().eq('id',id);
  Future<List<HackResource>> resources(String id) async { final rows=await client.from('resources').select().eq('hackathon_id',id).order('created_at'); return rows.map<HackResource>((r)=>HackResource.fromMap(r)).toList(); }
  Future<void> addResource(Map<String,dynamic> values) async { await client.from('resources').insert(values); }
  Future<List<HackNote>> notes(String id) async { final rows=await client.from('notes').select().eq('hackathon_id',id).order('created_at',ascending:false); return rows.map<HackNote>((r)=>HackNote.fromMap(r)).toList(); }
  Future<void> addNote(String id,String body) async { await client.from('notes').insert({'hackathon_id':id,'body':body}); }
  Future<void> updateNote(String id,String body) async { await client.from('notes').update({'body':body}).eq('id',id); }
  Future<void> deleteNote(String id) async { await client.from('notes').delete().eq('id',id); }
}
