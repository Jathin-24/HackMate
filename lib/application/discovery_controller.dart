import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/discovery_event.dart';
import 'providers.dart';

final discoverySearchProvider =
    FutureProvider.family<DiscoveryPage, DiscoveryQuery>(
      (ref, query) => ref
          .watch(repositoryProvider)
          .searchEvents(
            query: query.query,
            category: query.category,
            mode: query.mode,
            location: query.location,
            eligibility: query.eligibility,
            teamSize: query.teamSize,
            technology: query.technology,
            deadline: query.deadline,
            prize: query.prize,
            page: query.page,
          ),
    );

class DiscoveryQuery {
  const DiscoveryQuery({
    required this.query,
    this.category = '',
    this.mode = 'any',
    this.location = '',
    this.eligibility = '',
    this.teamSize = '',
    this.technology = '',
    this.deadline = '',
    this.prize = '',
    this.page = 0,
  });
  final String query,
      category,
      mode,
      location,
      eligibility,
      teamSize,
      technology,
      deadline,
      prize;
  final int page;
  @override
  bool operator ==(Object other) =>
      other is DiscoveryQuery &&
      query == other.query &&
      category == other.category &&
      mode == other.mode &&
      location == other.location &&
      eligibility == other.eligibility &&
      teamSize == other.teamSize &&
      technology == other.technology &&
      deadline == other.deadline &&
      prize == other.prize &&
      page == other.page;
  @override
  int get hashCode => Object.hash(
    query,
    category,
    mode,
    location,
    eligibility,
    teamSize,
    technology,
    deadline,
    prize,
    page,
  );
}
