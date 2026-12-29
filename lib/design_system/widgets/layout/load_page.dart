import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_radius.dart';
import 'package:we_can/design_system/tokens/app_spacing.dart';
import 'package:we_can/design_system/widgets/feedback/page_message.dart';
import 'package:we_can/design_system/widgets/feedback/skeleton.dart';
import 'package:we_can/design_system/widgets/layout/ask_page.dart';
import 'package:we_can/design_system/widgets/layout/page_inset.dart';

/// Stands in for a plain page until what it shows has loaded, and says so
/// when it does not. What was loaded before stays while it loads again.
class LoadPage<T extends Object> extends StatelessWidget {
  const LoadPage({
    required this.title,
    required this.value,
    required this.builder,
    required this.onRetry,
    required this.onBack,
    super.key,
  });

  final String title;
  final AsyncValue<T> value;
  final Widget Function(T data) builder;
  final VoidCallback onRetry;
  final VoidCallback onBack;

  static const _rows = 4;
  static const _rowHeight = 40.0;

  @override
  Widget build(BuildContext context) {
    final data = value.value;
    if (data != null) return builder(data);
    final strings = AppLocalizations.of(context);
    final error = value.error;
    final isOffline =
        error is AppException &&
        (error.failure == AppFailure.networkUnavailable ||
            error.failure == AppFailure.timeout);
    return AskPage(
      title: title,
      isStep: true,
      onBack: onBack,
      children: [
        if (error == null || value.isLoading)
          Skeleton(
            label: strings.homeLoading,
            child: PageInset(
              child: Column(
                spacing: AppSpacing.large,
                children: [
                  for (var row = 0; row < _rows; row++)
                    const SkeletonBox(
                      height: _rowHeight,
                      radius: AppRadius.large,
                    ),
                ],
              ),
            ),
          )
        else
          PageInset(
            child: PageMessage(
              title: isOffline ? strings.offlineTitle : strings.homeFailedTitle,
              message: isOffline ? strings.offlineBody : strings.homeFailedBody,
              actionLabel: strings.tryAgain,
              onAction: onRetry,
            ),
          ),
      ],
    );
  }
}
