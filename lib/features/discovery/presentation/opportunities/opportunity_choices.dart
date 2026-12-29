import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/choice.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';

/// What kinds of opportunities there are.
final opportunityCategoriesProvider = FutureProvider.autoDispose<List<Choice>>(
  (ref) => ref.watch(opportunityRepositoryProvider).categories(),
  retry: (_, _) => null,
);

/// What somebody can be good at.
final opportunitySkillsProvider = FutureProvider.autoDispose<List<Choice>>(
  (ref) => ref.watch(opportunityRepositoryProvider).skills(),
  retry: (_, _) => null,
);
