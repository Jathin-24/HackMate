import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import '../application/providers.dart';

class HistoryPage extends ConsumerWidget {const HistoryPage({super.key});
 @override Widget build(BuildContext context,WidgetRef ref){final data=ref.watch(hackathonsProvider);return Scaffold(appBar:AppBar(title:const Text('Hackathon history')),body:data.when(loading:()=>const Center(child:CircularProgressIndicator()),error:(e,s)=>const Center(child:Text('Could not load history.')),data:(items){final history=items.where((h)=>h.status!='active').toList()..sort((a,b)=>b.id.compareTo(a.id));if(history.isEmpty)return const Center(child:Padding(padding:EdgeInsets.all(28),child:Text('Completed and abandoned hackathons will appear here.')));return ListView(padding:const EdgeInsets.all(16),children:history.map((h)=>Card(child:ListTile(leading:CircleAvatar(child:Icon(h.status=='completed'?Icons.emoji_events_outlined:Icons.archive_outlined)),title:Text(h.name),subtitle:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[Text(h.status=='completed'?'Completed':'Abandoned'),if(h.achievement?.isNotEmpty==true)Text(h.achievement!),if(h.projectUrl?.isNotEmpty==true)Text('Project: ${h.projectUrl}')]),trailing:const Icon(Icons.chevron_right),onTap:()=>context.push('/hackathon/${h.id}'),onLongPress:h.projectUrl==null?null:()=>launchUrl(Uri.parse(h.projectUrl!),mode:LaunchMode.externalApplication)))).toList());}}));}
}
