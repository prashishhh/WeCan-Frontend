import 'package:we_can/features/discovery/domain/item_ref.dart';

/// Why somebody reports something, with the backend's codes.
enum ReportReason {
  incorrectPlaceData('incorrect_place_data'),
  harassment('harassment'),
  impersonation('impersonation'),
  scam('scam'),
  unsafeActivity('unsafe_activity'),
  objectionableContent('objectionable_content'),
  underAge('under_age'),
  selfHarm('self_harm'),
  childAbuse('child_abuse'),
  threat('threat');

  const ReportReason(this.code);

  final String code;

  /// Whether somebody may be in danger. WeCan is no emergency service, so
  /// the app says whom to call before it sends such a report.
  bool get isCritical => switch (this) {
    selfHarm || childAbuse || threat => true,
    _ => false,
  };

  /// The reasons the backend accepts for [type], in the order to show them.
  static List<ReportReason> of(ItemType type) => type == ItemType.place
      ? const [incorrectPlaceData, scam, unsafeActivity, objectionableContent]
      : [
          for (final reason in values)
            if (reason != incorrectPlaceData) reason,
        ];
}
