import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/layout/page_bar.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_safety.dart';
import 'package:we_can/features/discovery/presentation/now/request_actions.dart';
import 'package:we_can/features/discovery/presentation/now/requests_controller.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_problem.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';

/// One request to meet, opened from a notification. It may be over by then,
/// and the page does not say why.
class RequestPage extends ConsumerStatefulWidget {
  const RequestPage({
    required this.requestId,
    required this.onOpenProfile,
    required this.onOpenChat,
    required this.onSeeOthers,
    required this.onBack,
    required this.onFinishProfile,
    required this.onSessionEnded,
    super.key,
  });

  final String requestId;

  /// Called with the id of the other person.
  final ValueChanged<String> onOpenProfile;

  /// Called with the id of the chat.
  final ValueChanged<String> onOpenChat;
  final VoidCallback onSeeOthers;
  final VoidCallback onBack;
  final VoidCallback onFinishProfile;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<RequestPage> createState() => _RequestPageState();
}

class _RequestPageState extends ConsumerState<RequestPage>
    with ActionRunner, PersonSafety, NowSafety, RequestActions {
  @override
  void close() => widget.onBack();

  @override
  void endSession() => widget.onSessionEnded();

  @override
  void finishProfile() => widget.onFinishProfile();

  @override
  void openChat(String conversationId) => widget.onOpenChat(conversationId);

  @override
  void openProfile(String userId) => widget.onOpenProfile(userId);

  @override
  Future<void> reload() async =>
      ref.invalidate(requestProvider(widget.requestId));

  @override
  Widget build(BuildContext context) {
    final provider = requestProvider(widget.requestId);
    ref.listen(provider, (_, next) {
      if (next.error case AppException(failure: AppFailure.unauthorized)) {
        widget.onSessionEnded();
      }
    });
    final now = ref.watch(currentTimeProvider);
    final text = DiscoveryText(context, today: ref.watch(todayProvider));
    final state = ref.watch(provider);
    final request = state.hasError ? null : state.value;
    final isOver = request != null && !request.isOpenAt(now);
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            PageBar(title: text.strings.nowRequests, onBack: widget.onBack),
            Expanded(
              child: request != null && !isOver
                  ? SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.screenEdge),
                      child: requestEntry(request, now, text),
                    )
                  : isOver || (state.hasError && !state.isLoading)
                  ? SingleChildScrollView(
                      child: NowProblem(
                        error: isOver
                            ? const AppException(AppFailure.notFound)
                            : state.error,
                        onRetry: reload,
                        onFinishProfile: widget.onFinishProfile,
                        onSeeOthers: widget.onSeeOthers,
                      ),
                    )
                  : Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: text.strings.homeLoading,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
