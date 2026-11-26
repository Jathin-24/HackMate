import 'package:flutter_test/flutter_test.dart';
import 'package:hackmate/application/discovery_controller.dart';

void main() {
  test('discovery query equality includes every filter and page', () {
    const first = DiscoveryQuery(query: 'AI', category: 'AI / ML', mode: 'online',
      location: 'India', eligibility: 'students', teamSize: '2-4',
      technology: 'Gemini', deadline: 'December 2026', prize: 'cash', page: 0);
    const same = DiscoveryQuery(query: 'AI', category: 'AI / ML', mode: 'online',
      location: 'India', eligibility: 'students', teamSize: '2-4',
      technology: 'Gemini', deadline: 'December 2026', prize: 'cash', page: 0);
    const nextPage = DiscoveryQuery(query: 'AI', category: 'AI / ML', mode: 'online',
      location: 'India', eligibility: 'students', teamSize: '2-4',
      technology: 'Gemini', deadline: 'December 2026', prize: 'cash', page: 1);
    expect(first, same);
    expect(first.hashCode, same.hashCode);
    expect(first, isNot(nextPage));
  });
}
