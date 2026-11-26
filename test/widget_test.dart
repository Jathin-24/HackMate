import 'package:flutter_test/flutter_test.dart';
import 'package:hackmate/core/config.dart';

void main() {
 test('configuration is unavailable when credentials are not supplied', () {
  const config=AppConfig(supabaseUrl:'',supabaseAnonKey:'');
  expect(config.isConfigured,false);
 });
 test('configuration rejects template credentials', () {
  const config=AppConfig(supabaseUrl:'https://YOUR_PROJECT.supabase.co',supabaseAnonKey:'YOUR_SUPABASE_ANON_KEY');
  expect(config.isConfigured,false);
 });
}
