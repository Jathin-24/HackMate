import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config.dart';
import 'core/theme.dart';
import 'presentation/auth_page.dart';
import 'presentation/home_page.dart';
import 'presentation/hackathon_page.dart';
import 'presentation/add_hackathon_page.dart';
import 'presentation/explore_page.dart';
import 'presentation/settings_page.dart';
import 'presentation/history_page.dart';
import 'presentation/profile_page.dart';
import 'presentation/edit_hackathon_page.dart';

class HackMateApp extends ConsumerWidget {
  const HackMateApp({super.key});
  @override Widget build(BuildContext context, WidgetRef ref) {
    final configured=AppConfig.fromEnvironment().isConfigured;
    final router=GoRouter(initialLocation: configured ? '/login':'/setup', routes:[
      GoRoute(path:'/setup',builder:(c,s)=>const SetupPage()),
      GoRoute(path:'/login',builder:(c,s)=>const AuthPage()),
      GoRoute(path:'/home',builder:(c,s)=>const HomePage()),
      GoRoute(path:'/add',builder:(c,s){final extra=s.extra; if(extra is Map){return AddHackathonPage(initialUrl:extra['url']?.toString(),initialText:extra['text']?.toString(),externallyDiscovered:extra['external']==true);} return const AddHackathonPage();}),
      GoRoute(path:'/explore',builder:(c,s)=>const ExplorePage()),
      GoRoute(path:'/settings',builder:(c,s)=>const SettingsPage()),
      GoRoute(path:'/history',builder:(c,s)=>const HistoryPage()),
      GoRoute(path:'/profile',builder:(c,s)=>const ProfilePage()),
      GoRoute(path:'/hackathon/:id',builder:(c,s)=>HackathonPage(id:s.pathParameters['id']!)),
      GoRoute(path:'/edit-hackathon/:id',builder:(c,s)=>EditHackathonPage(id:s.pathParameters['id']!)),
    ], redirect:(context,state){
      if(!configured && state.matchedLocation!='/setup') return '/setup';
      if(configured){ final session=Supabase.instance.client.auth.currentSession; if(session==null && state.matchedLocation!='/login') return '/login'; if(session!=null && state.matchedLocation=='/login') return '/home'; }
      return null;
    });
    return MaterialApp.router(title:'HackMate', debugShowCheckedModeBanner:false, theme:AppTheme.light(), darkTheme:AppTheme.dark(), themeMode:ThemeMode.system, routerConfig:router);
  }
}
class SetupPage extends StatelessWidget { const SetupPage({super.key}); @override Widget build(BuildContext context)=>Scaffold(body:Center(child:Padding(padding:const EdgeInsets.all(28),child:Column(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.rocket_launch_rounded,size:54),const SizedBox(height:16),Text('Connect your Supabase project',style:Theme.of(context).textTheme.headlineSmall),const SizedBox(height:8),const Text('Run the app with --dart-define=SUPABASE_URL=... and --dart-define=SUPABASE_ANON_KEY=... after completing the README setup.',textAlign:TextAlign.center)])))); }
