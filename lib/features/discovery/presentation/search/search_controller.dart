import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/features/discovery/domain/area.dart';
import 'package:we_can/features/discovery/domain/search_repository.dart';
import 'package:we_can/features/discovery/domain/search_results.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';

/// What is searched for. It lives as long as the search page and is kept
/// nowhere else.
final class SearchRequest {
  const SearchRequest({this.text = '', this.isEverywhere = false});

  final String text;

  /// Looks in all of Nepal instead of the area of the home page.
  final bool isEverywhere;
}

final searchRequestProvider =
    NotifierProvider.autoDispose<SearchRequestController, SearchRequest>(
      SearchRequestController.new,
    );

class SearchRequestController extends Notifier<SearchRequest> {
  @override
  SearchRequest build() => const SearchRequest();

  void type(String text) {
    final trimmed = text.trim();
    if (trimmed == state.text) return;
    state = SearchRequest(text: trimmed, isEverywhere: state.isEverywhere);
  }

  void lookEverywhere({required bool isEverywhere}) =>
      state = SearchRequest(text: state.text, isEverywhere: isEverywhere);
}

/// The area that is searched, from the home page. Null means all of Nepal.
final searchAreaProvider = FutureProvider.autoDispose<Area?>((ref) {
  final isEverywhere = ref.watch(
    searchRequestProvider.select((request) => request.isEverywhere),
  );
  if (isEverywhere) return Future.value();
  return ref.watch(
    homeControllerProvider.selectAsync((data) => data.home.area),
  );
}, retry: (_, _) => null);

/// What the search finds. Null while the text is too short to search for.
///
/// A new text drops the search before it, and the server is asked only
/// after a short pause in typing. The old results stay until then.
final searchResultsProvider = FutureProvider.autoDispose<SearchResults?>((
  ref,
) async {
  final text = ref.watch(
    searchRequestProvider.select((request) => request.text),
  );
  final area = ref.watch(searchAreaProvider.future);
  final repository = ref.watch(searchRepositoryProvider);
  if (!SearchRepository.canSearch(text)) return null;
  var isReplaced = false;
  ref.onDispose(() => isReplaced = true);
  await Future<void>.delayed(_pause);
  final here = await area;
  if (isReplaced) return null;
  return repository.search(text, area: here);
}, retry: (_, _) => null);

const _pause = Duration(milliseconds: 300);
