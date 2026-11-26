class Hackathon {
  const Hackathon({required this.id, required this.name, this.organizer, this.description, this.registrationDeadline, this.startDate, this.endDate, this.status = 'active', this.progress = 0, this.sourceUrl, this.eligibility, this.teamSize, this.prizes, this.verificationStatus = 'awaiting_verification', this.eventMode, this.category, this.location, this.technology, this.importedFromUrl, this.sourceFilePath, this.projectUrl, this.achievement});
  final String id, name, status;
  final String? organizer, description, sourceUrl, eligibility, teamSize, prizes, verificationStatus, eventMode, category, location, technology, importedFromUrl, sourceFilePath, projectUrl, achievement;
  final DateTime? registrationDeadline, startDate, endDate;
  final double progress;
  factory Hackathon.fromMap(Map<String, dynamic> m) => Hackathon(id: m['id'], name: m['name'] ?? 'Untitled hackathon', organizer: m['organizer'], description: m['description'], registrationDeadline: _date(m['registration_deadline']), startDate: _date(m['start_date']), endDate: _date(m['end_date']), status: m['status'] ?? 'active', progress: (m['progress'] as num?)?.toDouble() ?? 0, sourceUrl: m['source_url'], eligibility: m['eligibility'], teamSize: m['team_size'], prizes: m['prizes'], verificationStatus: m['verification_status']??'awaiting_verification', eventMode: m['event_mode'], category: m['category'], location: m['location'], technology: m['technology'], importedFromUrl: m['imported_from_url'], sourceFilePath: m['source_file_path'], projectUrl: m['project_url'], achievement: m['achievement']);
  static DateTime? _date(dynamic v) => v == null ? null : DateTime.tryParse(v.toString())?.toLocal();
}
class HackTask {
  const HackTask({required this.id, required this.hackathonId, required this.title, this.description, this.dueAt, this.priority = 'medium', this.isDone = false, this.parentId, this.roundName, this.reminderMinutesBefore = 60});
  final String id, hackathonId, title, priority;
  final String? description, parentId, roundName;
  final DateTime? dueAt;
  final bool isDone;
  final int reminderMinutesBefore;
  factory HackTask.fromMap(Map<String,dynamic> m) => HackTask(id:m['id'], hackathonId:m['hackathon_id'], title:m['title'], description:m['description'], dueAt:m['due_at']==null?null:DateTime.tryParse(m['due_at'])?.toLocal(), priority:m['priority']??'medium', isDone:m['is_done']??false, parentId:m['parent_id'], roundName:m['round_name'], reminderMinutesBefore:(m['reminder_minutes_before'] as num?)?.toInt()??60);
}
class HackResource {
  const HackResource({required this.id, required this.hackathonId, required this.title, required this.url, this.kind='link', this.storagePath});
  final String id, hackathonId, title, url, kind;
  final String? storagePath;
  factory HackResource.fromMap(Map<String,dynamic> m)=>HackResource(id:m['id'],hackathonId:m['hackathon_id'],title:m['title'],url:m['url']??'',kind:m['kind']??'link',storagePath:m['storage_path']);
}

class HackNote {
  const HackNote({required this.id, required this.hackathonId, required this.body, this.createdAt});
  final String id, hackathonId, body;
  final DateTime? createdAt;
  factory HackNote.fromMap(Map<String,dynamic> m) => HackNote(id:m['id'],hackathonId:m['hackathon_id'],body:m['body'],createdAt:m['created_at']==null?null:DateTime.tryParse(m['created_at'].toString())?.toLocal());
}
