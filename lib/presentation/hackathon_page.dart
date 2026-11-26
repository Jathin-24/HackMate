import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import '../application/providers.dart';
import '../core/notifications.dart';
import '../domain/models.dart';

class HackathonPage extends ConsumerWidget {
  const HackathonPage({super.key, required this.id});
  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final list = ref.watch(hackathonsProvider);
    return list.when(
      loading: () => const Scaffold(body: Center(child: CircularProgressIndicator())),
      error: (e, s) => const Scaffold(body: Center(child: Text('Unable to load hackathon.'))),
      data: (items) {
        final matches = items.where((item) => item.id == id).toList();
        if (matches.isEmpty) return const Scaffold(body: Center(child: Text('Hackathon not found.')));
        final hackathon = matches.first;
        final tasks = ref.watch(tasksProvider(id));
        final resources = ref.watch(resourcesProvider(id));
        return DefaultTabController(
          length: 4,
          child: Scaffold(
            appBar: AppBar(
              title: Text(hackathon.name),
              bottom: const TabBar(isScrollable: true, tabs: [
                Tab(text: 'Overview'), Tab(text: 'Tasks'), Tab(text: 'Resources'), Tab(text: 'Notes'),
              ]),
              actions: [PopupMenuButton<String>(
                onSelected: (value) async {
                  if (value == 'delete') {
                    await ref.read(repositoryProvider).deleteHackathon(id);
                    ref.invalidate(hackathonsProvider);
                    if (context.mounted) Navigator.pop(context);
                  } else {
                    await ref.read(repositoryProvider).updateHackathon(id, {'status': value});
                    ref.invalidate(hackathonsProvider);
                  }
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'completed', child: Text('Mark completed')),
                  PopupMenuItem(value: 'abandoned', child: Text('Abandon')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              )],
            ),
            body: TabBarView(children: [
              ListView(padding: const EdgeInsets.all(20), children: [
                Text(hackathon.description ?? 'Add event notes and requirements here.', style: Theme.of(context).textTheme.bodyLarge),
                const SizedBox(height: 16),
                _Info(label: 'Organizer', value: hackathon.organizer ?? 'Not specified'),
                _Info(label: 'Eligibility', value: hackathon.eligibility ?? 'Not specified'),
                _Info(label: 'Team size', value: hackathon.teamSize ?? 'Not specified'),
                _Info(label: 'Registration deadline', value: hackathon.registrationDeadline == null ? 'Not specified' : DateFormat.yMMMd().format(hackathon.registrationDeadline!)),
                _Info(label: 'Event dates', value: '${hackathon.startDate == null ? 'TBD' : DateFormat.yMMMd().format(hackathon.startDate!)} – ${hackathon.endDate == null ? 'TBD' : DateFormat.yMMMd().format(hackathon.endDate!)}'),
                if (hackathon.sourceUrl != null) TextButton.icon(
                  onPressed: () => launchUrl(Uri.parse(hackathon.sourceUrl!), mode: LaunchMode.externalApplication),
                  icon: const Icon(Icons.open_in_new), label: const Text('Open event source'),
                ),
                _Info(label: 'Listing status', value: hackathon.verificationStatus == 'externally_discovered' ? 'Externally discovered · not organizer verified' : hackathon.verificationStatus ?? 'Awaiting verification'),
                _HistoryDetails(hackathon: hackathon, id: id),
              ]),
              tasks.when(loading: () => const Center(child: CircularProgressIndicator()), error: (e, s) => const Center(child: Text('Could not load tasks')), data: (rows) => _Tasks(id: id, rows: rows)),
              resources.when(loading: () => const Center(child: CircularProgressIndicator()), error: (e, s) => const Center(child: Text('Could not load resources')), data: (rows) => _Resources(id: id, rows: rows)),
              _Notes(id: id),
            ]),
          ),
        );
      },
    );
  }
}
class _HistoryDetails extends ConsumerWidget {const _HistoryDetails({required this.hackathon,required this.id});final Hackathon hackathon;final String id;
 @override Widget build(BuildContext context,WidgetRef ref)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[const Divider(),Text('Project & achievement',style:Theme.of(context).textTheme.titleMedium),if(hackathon.projectUrl!=null)TextButton.icon(onPressed:()=>launchUrl(Uri.parse(hackathon.projectUrl!),mode:LaunchMode.externalApplication),icon:const Icon(Icons.open_in_new),label:const Text('Open project')),if(hackathon.achievement!=null)Text(hackathon.achievement!),Align(alignment:Alignment.centerLeft,child:TextButton.icon(onPressed:()async{final project=TextEditingController(text:hackathon.projectUrl??'');final achievement=TextEditingController(text:hackathon.achievement??'');final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Project details'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:project,decoration:const InputDecoration(labelText:'Project / demo URL')),TextField(controller:achievement,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Achievement / outcome'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))]));if(ok==true){final uri=Uri.tryParse(project.text.trim());if(project.text.trim().isNotEmpty&&(uri==null||!uri.hasScheme)){ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Enter a valid project URL.')));return;}await ref.read(repositoryProvider).updateHackathon(id,{'project_url':project.text.trim().isEmpty?null:project.text.trim(),'achievement':achievement.text.trim().isEmpty?null:achievement.text.trim()});ref.invalidate(hackathonsProvider);}project.dispose();achievement.dispose();},icon:const Icon(Icons.edit_outlined),label:const Text('Add / edit project details')))]);
}
class _Info extends StatelessWidget{const _Info({required this.label,required this.value});final String label,value;@override Widget build(BuildContext context)=>ListTile(contentPadding:EdgeInsets.zero,title:Text(label,style:const TextStyle(fontWeight:FontWeight.bold)),subtitle:Text(value));}
class _Tasks extends ConsumerWidget {
 const _Tasks({required this.id,required this.rows}); final String id; final List rows;
 @override Widget build(BuildContext context,WidgetRef ref)=>Column(children:[
  Expanded(child:rows.isEmpty?const Center(child:Text('No tasks yet. Add your first action.')):ListView(children:rows.map((t){
   final task=t;
   return Card(child:Padding(padding:const EdgeInsets.symmetric(vertical:4),child:Row(children:[
    Checkbox(value:task.isDone,onChanged:(v)async{await ref.read(repositoryProvider).updateTask(task.id,{'is_done':v});if(v==true){await NotificationService.instance.cancelTask(task.id);}else if(task.dueAt!=null){await NotificationService.instance.scheduleTask(taskId:task.id,title:task.title,dueAt:task.dueAt!,minutesBefore:task.reminderMinutesBefore);}ref.invalidate(tasksProvider(id));ref.invalidate(hackathonsProvider);}),
    Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(task.title,style:TextStyle(fontWeight:FontWeight.w600,decoration:task.isDone?TextDecoration.lineThrough:null)),if(task.description!=null&&task.description!.isNotEmpty)Text(task.description!,maxLines:2,overflow:TextOverflow.ellipsis,style:Theme.of(context).textTheme.bodySmall),Text('${task.priority} priority${task.dueAt==null?'':' • ${DateFormat.yMMMd().format(task.dueAt!)}'}${task.parentId!=null?' • Subtask':''}',style:Theme.of(context).textTheme.bodySmall)])),
    PopupMenuButton<String>(onSelected:(action)async{if(action=='delete'){await ref.read(repositoryProvider).deleteTask(task.id);await NotificationService.instance.cancelTask(task.id);}else if(action=='edit'||action=='subtask'){final values=await _taskEditor(context,initial:action=='edit'?task:null,parentId:action=='subtask'?task.id:null);if(values!=null){if(action=='edit'){await ref.read(repositoryProvider).updateTask(task.id,values);if(task.dueAt!=null)await NotificationService.instance.cancelTask(task.id);final due=values['due_at'];if(due!=null&&values['is_done']!=true){await NotificationService.instance.scheduleTask(taskId:task.id,title:values['title'] as String,dueAt:DateTime.parse(due as String),minutesBefore:values['reminder_minutes_before'] as int);}}else{final created=await ref.read(repositoryProvider).addTask(values);final due=created.dueAt;if(due!=null)await NotificationService.instance.scheduleTask(taskId:created.id,title:created.title,dueAt:due,minutesBefore:created.reminderMinutesBefore);}}}ref.invalidate(tasksProvider(id));ref.invalidate(hackathonsProvider);},itemBuilder:(_)=>const [PopupMenuItem(value:'edit',child:Text('Edit task')),PopupMenuItem(value:'subtask',child:Text('Add subtask')),PopupMenuItem(value:'delete',child:Text('Delete'))])
   ])));
  }).toList())),
  Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:()async{final values=await _taskEditor(context);if(values==null)return;final created=await ref.read(repositoryProvider).addTask({...values,'hackathon_id':id});if(created.dueAt!=null&&!created.isDone){await NotificationService.instance.scheduleTask(taskId:created.id,title:created.title,dueAt:created.dueAt!,minutesBefore:created.reminderMinutesBefore);}ref.invalidate(tasksProvider(id));ref.invalidate(hackathonsProvider);},icon:const Icon(Icons.add),label:const Text('Add task')))
 ]);
}

Future<Map<String,dynamic>?> _taskEditor(BuildContext context,{dynamic initial,String? parentId})async{
 final title=TextEditingController(text:initial?.title??'');final description=TextEditingController(text:initial?.description??'');final round=TextEditingController(text:initial?.roundName??'');String priority=initial?.priority??'medium';DateTime? due=initial?.dueAt;int reminder=initial?.reminderMinutesBefore??NotificationService.instance.defaultMinutesBefore;
 final result=await showDialog<Map<String,dynamic>>(context:context,builder:(ctx)=>StatefulBuilder(builder:(ctx,setState)=>AlertDialog(title:Text(parentId!=null?'New subtask':initial==null?'New task':'Edit task'),content:SingleChildScrollView(child:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:title,decoration:const InputDecoration(labelText:'Task title *')),TextField(controller:description,minLines:2,maxLines:4,decoration:const InputDecoration(labelText:'Description')),TextField(controller:round,decoration:const InputDecoration(labelText:'Round (optional)')),const SizedBox(height:8),DropdownButtonFormField<String>(value:priority,decoration:const InputDecoration(labelText:'Priority'),items:const [DropdownMenuItem(value:'low',child:Text('Low')),DropdownMenuItem(value:'medium',child:Text('Medium')),DropdownMenuItem(value:'high',child:Text('High')),DropdownMenuItem(value:'urgent',child:Text('Urgent'))],onChanged:(v)=>setState(()=>priority=v??'medium')),ListTile(contentPadding:EdgeInsets.zero,title:const Text('Due date'),subtitle:Text(due==null?'No due date':DateFormat.yMMMd().format(due!)),trailing:IconButton(icon:const Icon(Icons.calendar_month),onPressed:()async{final picked=await showDatePicker(context:ctx,firstDate:DateTime.now().subtract(const Duration(days:365)),lastDate:DateTime.now().add(const Duration(days:3650)),initialDate:due??DateTime.now());if(picked!=null)setState(()=>due=DateTime(picked.year,picked.month,picked.day,9));})),DropdownButtonFormField<int>(value:reminder,decoration:const InputDecoration(labelText:'Local reminder'),items:const [DropdownMenuItem(value:0,child:Text('Off')),DropdownMenuItem(value:15,child:Text('15 minutes before')),DropdownMenuItem(value:30,child:Text('30 minutes before')),DropdownMenuItem(value:60,child:Text('1 hour before')),DropdownMenuItem(value:1440,child:Text('1 day before')),DropdownMenuItem(value:2880,child:Text('2 days before'))],onChanged:(v)=>setState(()=>reminder=v??60))])),actions:[TextButton(onPressed:()=>Navigator.pop(ctx),child:const Text('Cancel')),FilledButton(onPressed:(){if(title.text.trim().isEmpty)return;Navigator.pop(ctx,{'title':title.text.trim(),'description':description.text.trim().isEmpty?null:description.text.trim(),'priority':priority,'due_at':due?.toIso8601String(),'reminder_minutes_before':reminder,'parent_id':parentId??initial?.parentId,'round_name':round.text.trim().isEmpty?null:round.text.trim(),'is_done':initial?.isDone??false});},child:const Text('Save'))])));
 title.dispose();description.dispose();round.dispose();return result;
}
class _Resources extends ConsumerWidget{const _Resources({required this.id,required this.rows});final String id;final List rows;@override Widget build(BuildContext context,WidgetRef ref)=>Column(children:[Expanded(child:rows.isEmpty?const Center(child:Text('Keep project links and files here.')):ListView(children:rows.map((r)=>ListTile(leading:const Icon(Icons.link),title:Text(r.title),subtitle:Text(r.kind),onTap:()=>launchUrl(Uri.parse(r.url),mode:LaunchMode.externalApplication))).toList())),Padding(padding:const EdgeInsets.all(12),child:FilledButton.icon(onPressed:()async{final title=TextEditingController(),url=TextEditingController();final ok=await showDialog<bool>(context:context,builder:(ctx)=>AlertDialog(title:const Text('Save a resource'),content:Column(mainAxisSize:MainAxisSize.min,children:[TextField(controller:title,decoration:const InputDecoration(labelText:'Title')),TextField(controller:url,decoration:const InputDecoration(labelText:'URL'))]),actions:[TextButton(onPressed:()=>Navigator.pop(ctx,false),child:const Text('Cancel')),FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:const Text('Save'))]));if(ok==true&&Uri.tryParse(url.text)?.hasAbsolutePath==true){await ref.read(repositoryProvider).addResource({'hackathon_id':id,'title':title.text.trim().isEmpty?url.text:url.text,'url':url.text.trim(),'kind':'link'});ref.invalidate(resourcesProvider(id));}},icon:const Icon(Icons.add),label:const Text('Add resource')))]);}
class _Notes extends ConsumerStatefulWidget{const _Notes({required this.id});final String id;@override ConsumerState<_Notes> createState()=>_NotesState();}
class _NotesState extends ConsumerState<_Notes>{final c=TextEditingController();bool busy=false;@override Widget build(BuildContext context)=>Padding(padding:const EdgeInsets.all(20),child:Column(children:[TextField(controller:c,minLines:6,maxLines:12,decoration:const InputDecoration(labelText:'Quick notes',alignLabelWithHint:true)),const SizedBox(height:12),FilledButton(onPressed:busy?null:()async{if(c.text.trim().isEmpty)return;setState(()=>busy=true);try{await ref.read(repositoryProvider).addNote(widget.id,c.text.trim());c.clear();if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Note saved.')));}catch(_){if(mounted)ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Could not save note.')));}finally{if(mounted)setState(()=>busy=false);}},child:const Text('Save note'))]));}
