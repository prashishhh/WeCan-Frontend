import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/buttons/pill_button.dart';
import 'package:we_can/features/discovery/domain/now_people.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/now/now_words.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_entry.dart';
import 'package:we_can/features/discovery/presentation/now/widgets/now_face.dart';

/// Somebody who is free, in the list. Asking happens on their page, where
/// a note can be added and the advice for a first meeting stands.
class FreePersonEntry extends StatelessWidget {
  const FreePersonEntry({
    required this.free,
    required this.now,
    required this.text,
    required this.onOpen,
    super.key,
  });

  final FreePerson free;
  final DateTime now;
  final DiscoveryText text;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final name = free.person.name;
    return NowEntry(
      headline: free.details.headline(strings),
      name: name,
      detail: free.details.about(strings),
      face: NowFaceAndTime(
        photo: free.person.photo?.small,
        fraction: free.ringAt(now),
        left: nowShortLeft(free.leftAt(now), strings),
        label: text.timeLeft(free.leftAt(now)),
      ),
      onTap: onOpen,
      actions: [
        if (free.isInvited)
          NowStateWord(strings.nowAsked)
        else
          PillButton(
            label: strings.nowAsk,
            semanticLabel: strings.nowAskName(name),
            onTap: onOpen,
          ),
      ],
    );
  }
}

/// A face in its ring with the time under it.
class NowFaceAndTime extends StatelessWidget {
  const NowFaceAndTime({
    required this.photo,
    required this.fraction,
    required this.left,
    required this.label,
    super.key,
  });

  final String? photo;
  final double fraction;

  /// The time in short, such as "50 min".
  final String left;

  /// The time in words, for screen readers.
  final String label;

  static const _size = 104.0;

  @override
  Widget build(BuildContext context) => Column(
    spacing: AppSpacing.extraSmall,
    children: [
      NowFace(photo: photo, fraction: fraction, size: _size),
      Text(
        left,
        semanticsLabel: label,
        style: AppTypography.footnote
            .withWeight(FontWeight.w600)
            .style(AppPanelColors.of(context).secondary),
      ),
    ],
  );
}

/// A word in the place of a button, once there is nothing left to press.
class NowStateWord extends StatelessWidget {
  const NowStateWord(this.word, {super.key});

  final String word;

  @override
  Widget build(BuildContext context) => ConstrainedBox(
    constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
    child: Center(
      widthFactor: 1,
      heightFactor: 1,
      child: Text(
        word,
        style: AppTypography.subheadline
            .withWeight(FontWeight.w600)
            .style(AppPanelColors.of(context).secondary),
      ),
    ),
  );
}
