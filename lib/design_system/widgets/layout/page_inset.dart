import 'package:material_ui/material_ui.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';

/// The side margins of a page, with a readable width on a tablet.
class PageInset extends StatelessWidget {
  const PageInset({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) => Center(
    heightFactor: 1,
    child: ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: AppSpacing.contentMaxWidth),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenEdge),
        child: SizedBox(width: double.infinity, child: child),
      ),
    ),
  );
}
