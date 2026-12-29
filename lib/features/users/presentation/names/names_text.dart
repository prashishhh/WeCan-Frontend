import 'package:intl/intl.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';

/// The day in Nepal at [moment], such as "28 January".
String namesDate(DateTime moment, AppLocalizations strings) =>
    DateFormat('d MMMM', strings.localeName).format(NepalTime.of(moment));

/// Explains why a name was not saved, when the name itself is not the
/// reason.
String namesFailureText(AppException error, AppLocalizations strings) =>
    switch (error.failure) {
      AppFailure.networkUnavailable ||
      AppFailure.timeout => strings.actionOffline,
      AppFailure.rateLimited => strings.actionTooMany,
      _ => strings.actionFailed,
    };
