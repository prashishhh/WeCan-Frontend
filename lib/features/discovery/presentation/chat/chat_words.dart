import 'package:intl/intl.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/core/time/nepal_time.dart';
import 'package:we_can/features/discovery/domain/conversation.dart';
import 'package:we_can/features/discovery/presentation/discovery_text.dart';

/// The words about a chat, the same in the list and on its page.
extension ChatWords on Conversation {
  /// Whom it is with, or the title of the activity.
  String name(AppLocalizations strings) => isGroup
      ? groupTitle ?? strings.chatGroup
      : person?.name ?? strings.chatDeletedPerson;

  /// The last message in one line, and who wrote it where that is not
  /// clear.
  String lastWords(AppLocalizations strings) {
    final last = lastMessage;
    if (last == null) return strings.chatsSayHello;
    final words = last.text;
    if (words == null) return strings.chatDeletedMessage;
    if (last.isMine) return strings.chatsYouWrote(words);
    return isGroup
        ? strings.chatsSomebodyWrote(
            last.senderName ?? strings.chatDeletedPerson,
            words,
          )
        : words;
  }
}

/// "tomorrow, 5:15 PM", within a sentence.
String chatUntil(DateTime moment, DiscoveryText text) => text.strings.chatUntil(
  switch (NepalTime.dayOf(moment).difference(text.today).inDays) {
    0 => 'today',
    1 => 'tomorrow',
    _ => 'other',
  },
  text.date(moment),
  text.time(moment),
);

/// When something was written: "9:12 AM" today, "Yesterday", "Friday" within
/// a week, and "12 Dec" before that.
String chatWhen(DateTime moment, DiscoveryText text) {
  final locale = text.strings.localeName;
  final day = NepalTime.of(moment);
  return switch (text.today.difference(NepalTime.dayOf(moment)).inDays) {
    <= 0 => text.time(moment),
    1 => text.strings.dayYesterday,
    < 7 => DateFormat.EEEE(locale).format(day),
    _ when day.year == text.today.year => DateFormat(
      'd MMM',
      locale,
    ).format(day),
    _ => DateFormat('d MMM y', locale).format(day),
  };
}
