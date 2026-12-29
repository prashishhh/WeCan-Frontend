import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/inputs/headline_field.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';
import 'package:we_can/features/discovery/domain/discovery_item.dart';
import 'package:we_can/features/discovery/presentation/action_runner.dart';
import 'package:we_can/features/discovery/presentation/discovery_providers.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/people/people_actions.dart';
import 'package:we_can/features/discovery/presentation/people/people_controllers.dart';
import 'package:we_can/features/discovery/presentation/people/widgets/person_entry.dart';
import 'package:we_can/features/discovery/presentation/safety/person_safety.dart';
import 'package:we_can/features/registration/domain/username_rules.dart';

/// Finds one person by their whole username.
///
/// It never looks while the person is still writing: every try counts
/// towards the profiles somebody may open in an hour, so that nobody can
/// guess their way through all usernames.
class FindPersonPage extends ConsumerStatefulWidget {
  const FindPersonPage({
    required this.onOpen,
    required this.onClose,
    required this.onSessionEnded,
    super.key,
  });

  final ValueChanged<HomeDestination> onOpen;
  final VoidCallback onClose;
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<FindPersonPage> createState() => _FindPersonPageState();
}

class _FindPersonPageState extends ConsumerState<FindPersonPage>
    with ActionRunner, PersonSafety, PeopleActions {
  final _username = TextEditingController();

  /// Whose page was found, and whether nobody was.
  String? _foundId;
  var _isUnknown = false;

  /// A username has no other characters, and people paste it with the "@".
  static final _allowed = FilteringTextInputFormatter.allow(
    RegExp('[A-Za-z0-9._]'),
  );

  @override
  void dispose() {
    _username.dispose();
    super.dispose();
  }

  @override
  void open(HomeDestination destination) => widget.onOpen(destination);

  @override
  void endSession() => widget.onSessionEnded();

  @override
  Future<void> reload() async {
    if (_foundId case final id?) ref.invalidate(personProvider(id));
  }

  @override
  void afterBlock(String userId) {
    super.afterBlock(userId);
    setState(() => _foundId = null);
  }

  Future<void> _find() async {
    FocusScope.of(context).unfocus();
    await run(() async {
      try {
        final found = await ref
            .read(peopleRepositoryProvider)
            .byUsername(_username.text);
        if (mounted) setState(() => _foundId = found.person.id);
      } on AppException catch (error) {
        if (error.failure != AppFailure.notFound) rethrow;
        if (mounted) setState(() => _isUnknown = true);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final foundId = _foundId;
    // Watched, so the row knows of a request that was sent meanwhile.
    final person = foundId == null
        ? null
        : ref.watch(personProvider(foundId)).value?.person;
    return AskPage(
      onBack: widget.onClose,
      buttonLabel: person == null
          ? strings.meetFindAction
          : strings.meetSeeProfile,
      isBusy: isBusy || foundId != null && person == null,
      onDone: person != null
          ? () => open(ItemDestination(person))
          : _username.text.isEmpty || _isUnknown
          ? null
          : _find,
      children: [
        PageInset(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.smallMedium,
            children: [
              Semantics(
                header: true,
                child: Text(
                  strings.meetFind,
                  style: AppTypography.title3.style(
                    AppPanelColors.of(context).secondary,
                  ),
                ),
              ),
              HeadlineField(
                controller: _username,
                label: strings.meetFind,
                // One more, for the "@" somebody types.
                longest: UsernameRules.maxLength + 1,
                prefix: '@',
                isName: true,
                autofocus: true,
                enabled: !isBusy,
                capitalization: TextCapitalization.none,
                inputFormatters: [_allowed],
                onChanged: () => setState(() {
                  _foundId = null;
                  _isUnknown = false;
                }),
              ),
              if (person != null)
                _found(person)
              else if (_isUnknown)
                AskHint(strings.meetNotFound, tone: HintTone.bad)
              else
                AskHint(strings.meetFindHint),
            ],
          ),
        ),
      ],
    );
  }

  Widget _found(Person person) => Padding(
    padding: const EdgeInsets.only(top: AppSpacing.medium),
    child: PersonEntry(
      person: person,
      onOpen: () => open(ItemDestination(person)),
      onConnect: () => connect(person.id, person.displayName),
      onChat: () => openChatWith(person.id),
      onMore: () => openMenu(userId: person.id, name: person.displayName),
    ),
  );
}
