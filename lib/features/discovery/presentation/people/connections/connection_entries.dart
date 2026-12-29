import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/layout/card_rail.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/media/photo.dart';
import 'package:we_can/design_system/widgets/media/photo_or.dart';
import 'package:we_can/features/discovery/domain/connection.dart';
import 'package:we_can/features/discovery/presentation/widgets/letter_face.dart';

const _aWeek = 7;

int _daysSince(Connection one, DateTime today) =>
    today.difference(NepalTime.dayOf(one.since)).inDays;

/// Whether the two connected within the last seven days.
bool isNewConnection(Connection one, {required DateTime today}) =>
    _daysSince(one, today) < _aWeek;

/// "Since today", "Since Sunday", "Since 12 Dec", or "Since November" once
/// the day no longer matters.
String sinceText(
  Connection one, {
  required DateTime today,
  required BuildContext context,
}) {
  final strings = AppLocalizations.of(context);
  final locale = Localizations.localeOf(context).toString();
  final day = NepalTime.of(one.since);
  final days = _daysSince(one, today);
  if (days <= 0) return strings.meetSinceToday;
  final format = days < _aWeek
      ? DateFormat.EEEE(locale)
      : days < _aWeek * 6
      ? DateFormat('d MMM', locale)
      : day.year == today.year
      ? DateFormat.MMMM(locale)
      : DateFormat('MMMM y', locale);
  return strings.meetSince(format.format(day));
}

/// The connections of the last days as portraits in a row that scrolls
/// sideways. A tap opens the chat, because a hello comes next.
class NewConnections extends StatelessWidget {
  const NewConnections({
    required this.connections,
    required this.today,
    required this.onChat,
    super.key,
  });

  final List<Connection> connections;
  final DateTime today;
  final ValueChanged<Connection> onChat;

  static const _width = 156.0;

  @override
  Widget build(BuildContext context) => CardRail(
    cardWidth: _width,
    children: [
      for (final one in connections)
        _Portrait(
          key: ValueKey(one.id),
          connection: one,
          since: sinceText(one, today: today, context: context),
          onTap: () => onChat(one),
        ),
    ],
  );
}

class _Portrait extends StatelessWidget {
  const _Portrait({
    required this.connection,
    required this.since,
    required this.onTap,
    super.key,
  });

  final Connection connection;
  final String since;
  final VoidCallback onTap;

  static const _height = 190.0;
  static const _maxScale = 1.2;

  /// A face is mostly in the upper part.
  static const _onFace = Alignment(0, -0.6);

  @override
  Widget build(BuildContext context) {
    final person = connection.person;
    final colors = AppPanelColors.of(context);
    return Pressable(
      onTap: onTap,
      label:
          '${AppLocalizations.of(context).meetChatWith(person.name)}, $since',
      radius: AppRadius.extraLarge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _height,
            width: double.infinity,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.extraLarge),
              child: PhotoOr(
                source: person.photo?.large,
                builder: (context, photo, onFailed) => photo == null
                    ? ColoredBox(
                        color: colors.tint,
                        child: Center(
                          child: LetterFace(
                            photo: null,
                            name: person.name,
                            size: NewConnections._width,
                          ),
                        ),
                      )
                    : Photo(
                        photo,
                        preview: person.photo?.small,
                        alignment: _onFace,
                        onFailed: onFailed,
                      ),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.small),
          // The portrait keeps its width, so a word has to fit into it.
          MediaQuery.withClampedTextScaling(
            maxScaleFactor: _maxScale,
            child: _Names(name: person.name, since: since),
          ),
        ],
      ),
    );
  }
}

class _Names extends StatelessWidget {
  const _Names({required this.name, required this.since});

  final String name;
  final String since;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        name,
        style: AppTypography.title2
            .withWeight(FontWeight.w700)
            .style(Theme.of(context).colorScheme.onSurface),
      ),
      Text(
        since,
        style: AppTypography.subheadline.style(
          AppPanelColors.of(context).secondary,
        ),
      ),
    ],
  );
}

/// One connection in the list of all of them.
class ConnectionRow extends StatelessWidget {
  const ConnectionRow({
    required this.connection,
    required this.today,
    required this.onOpen,
    required this.onChat,
    required this.onMore,
    super.key,
  });

  final Connection connection;
  final DateTime today;

  /// Null while the other person hides their profile.
  final VoidCallback? onOpen;
  final VoidCallback onChat;
  final VoidCallback onMore;

  static const face = 72.0;

  /// From here on the steps stand below the name.
  static const _largeText = 1.5;

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final person = connection.person;
    final onOpen = this.onOpen;
    final names = Row(
      spacing: AppSpacing.medium,
      children: [
        LetterFace(photo: person.photo?.small, name: person.name, size: face),
        Expanded(
          child: _Names(
            name: person.name,
            since: sinceText(connection, today: today, context: context),
          ),
        ),
      ],
    );
    final who = onOpen == null
        ? names
        : Pressable(onTap: onOpen, radius: AppRadius.medium, child: names);
    final steps = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        PillButton(
          label: strings.meetChat,
          semanticLabel: strings.meetChatWith(person.name),
          kind: PillKind.quiet,
          onTap: onChat,
        ),
        Pressable(
          onTap: onMore,
          label: strings.meetMore(person.name),
          radius: AppRadius.pill,
          child: SizedBox.square(
            dimension: AppSpacing.minTapTarget,
            child: Center(
              child: AppIcon(
                AppIcons.more,
                color: AppPanelColors.of(context).secondary,
              ),
            ),
          ),
        ),
      ],
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.mediumLarge),
      child: MediaQuery.textScalerOf(context).scale(1) >= _largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: AppSpacing.small,
              children: [who, steps],
            )
          : Row(
              children: [
                Expanded(child: who),
                steps,
              ],
            ),
    );
  }
}
