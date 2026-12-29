import 'package:material_ui/material_ui.dart';
import 'package:we_can/features/discovery/domain/own_plan.dart';
import 'package:we_can/features/discovery/domain/photo_links.dart';
import 'package:we_can/features/discovery/domain/plan_form.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_colors.dart';
import 'package:we_can/features/discovery/presentation/plan/plan_facts.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_buttons.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_look.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_toolbar.dart';
import 'package:we_can/features/discovery/presentation/plan/widgets/plan_words.dart';

/// The plan as others will see it, before anybody does. It looks like the
/// page of the plan itself.
class PlanPreview extends StatelessWidget {
  const PlanPreview({
    required this.form,
    required this.ownPhoto,
    required this.cover,
    required this.category,
    required this.text,
    required this.isBusy,
    required this.onPublish,
    required this.onSave,
    required this.onCover,
    required this.onBack,
    super.key,
  });

  final PlanForm form;
  final String? ownPhoto;

  /// The photo of an event, also while the team looks at it.
  final PhotoLinks? cover;

  /// The name of its category, which stands in for a missing cover.
  final String category;
  final DiscoveryText text;
  final bool isBusy;
  final VoidCallback onPublish;

  /// Saves a draft, or the changes of a plan that is on already.
  final VoidCallback onSave;

  /// Chooses the photo of an event.
  final VoidCallback onCover;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    final strings = text.strings;
    final colors = PlanColors.of(context, form.type);
    final isActivity = form.type == PlanType.activity;
    final description = form.description.trim();
    final publish = (label: strings.makePlanPublish, onTap: onPublish);
    final save = (label: strings.makePlanSave, onTap: onSave);
    return PlanLook(
      picture: isActivity
          ? HostPicture(name: strings.planHostYou, photo: ownPhoto)
          : CoverPicture(cover: cover, category: category),
      startsAt: form.startsAt,
      title: form.title.trim(),
      text: text,
      tag: strings.makePlanPreview,
      toolbar: PlanToolbar(isStep: true, onClose: onBack),
      buttons: [
        if (form.isPublished)
          PlanButtons(
            colors: colors,
            isBusy: isBusy,
            main: (label: strings.makePlanSaveChanges, onTap: onSave),
            tip: isActivity
                ? strings.makePlanActivityNote
                : strings.makePlanEventNote,
          )
        else if (isActivity)
          PlanButtons(
            colors: colors,
            isBusy: isBusy,
            main: publish,
            second: save,
          )
        else
          PlanButtons(
            colors: colors,
            isBusy: isBusy,
            main: publish,
            pair: (
              (
                label: cover == null ? strings.coverAdd : strings.coverChange,
                onTap: onCover,
              ),
              save,
            ),
          ),
      ],
      children: [
        if (description.isNotEmpty) PlanAbout(description, colors: colors),
        PlanFacts(formFacts(form, text), colors: colors),
      ],
    );
  }
}
