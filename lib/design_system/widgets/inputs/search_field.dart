import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/theme/app_panel_colors.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/tokens/app_typography.dart';
import 'package:we_can/design_system/widgets/feedback/pressable.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';

/// One line to search in, with a word that clears it once there is text.
///
/// The keyboard learns nothing from what is typed: a search can be private.
class SearchField extends StatelessWidget {
  const SearchField({
    required this.controller,
    required this.label,
    required this.hint,
    required this.clearLabel,
    required this.onChanged,
    required this.longest,
    super.key,
  });

  final TextEditingController controller;

  /// Read by screen readers.
  final String label;
  final String hint;
  final String clearLabel;

  /// Also called when the text is cleared.
  final ValueChanged<String> onChanged;

  /// The most UTF-16 code units, which is how the backend counts. A letter
  /// with its vowel sign can be more than one.
  final int longest;

  static const _icon = 20.0;

  /// From here on the words need the room of the icon.
  static const _largeText = 1.5;

  void _clear() {
    controller.clear();
    onChanged('');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final colors = AppPanelColors.of(context);
    const none = OutlineInputBorder(borderSide: BorderSide.none);
    return Container(
      constraints: const BoxConstraints(minHeight: AppSpacing.minTapTarget),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.medium),
      child: Row(
        children: [
          if (MediaQuery.textScalerOf(context).scale(1) < _largeText) ...[
            AppIcon(AppIcons.search, size: _icon, color: colors.secondary),
            const SizedBox(width: AppSpacing.smallMedium),
          ],
          Expanded(
            child: Semantics(
              label: label,
              child: TextField(
                controller: controller,
                autofocus: true,
                autocorrect: false,
                enableIMEPersonalizedLearning: false,
                textInputAction: TextInputAction.search,
                inputFormatters: [
                  TextInputFormatter.withFunction(
                    (before, after) =>
                        after.text.length <= longest ? after : before,
                  ),
                ],
                onChanged: onChanged,
                style: AppTypography.body.style(scheme.onSurface),
                decoration: InputDecoration(
                  hintText: hint,
                  hintStyle: AppTypography.body.style(colors.secondary),
                  hintMaxLines: 1,
                  filled: false,
                  isDense: true,
                  contentPadding: const EdgeInsets.symmetric(
                    vertical: AppSpacing.smallMedium,
                  ),
                  border: none,
                  enabledBorder: none,
                  focusedBorder: none,
                ),
              ),
            ),
          ),
          ValueListenableBuilder(
            valueListenable: controller,
            builder: (context, value, _) => value.text.isEmpty
                ? const SizedBox(width: AppSpacing.mediumLarge)
                : Pressable(
                    onTap: _clear,
                    radius: AppRadius.pill,
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: AppSpacing.minTapTarget,
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.medium,
                      ),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          clearLabel,
                          style: AppTypography.subheadline
                              .withWeight(FontWeight.w600)
                              .style(scheme.onSurface),
                        ),
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
