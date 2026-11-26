class AppConfig {
  const AppConfig({required this.supabaseUrl, required this.supabaseAnonKey});
  final String supabaseUrl;
  final String supabaseAnonKey;
  bool get isConfigured => supabaseUrl.startsWith('https://') && supabaseAnonKey.isNotEmpty && !supabaseAnonKey.contains('YOUR_');
  factory AppConfig.fromEnvironment() => const AppConfig(
    supabaseUrl: String.fromEnvironment('SUPABASE_URL'),
    supabaseAnonKey: String.fromEnvironment('SUPABASE_ANON_KEY'),
  );
}
