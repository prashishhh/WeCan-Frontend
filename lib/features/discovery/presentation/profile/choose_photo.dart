import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/photos/photo_picker.dart';
import 'package:we_can/features/discovery/presentation/profile/profile_part.dart';

/// Lets the person choose a picture and hands it to [use], which shows it
/// and sends it. Returns whether it was sent. [onUnreadable] is called when
/// the phone cannot read the picture.
Future<bool> choosePhoto(
  WidgetRef ref, {
  required UsePhoto use,
  required void Function() onUnreadable,
  String? replaces,
}) async {
  final String? path;
  try {
    path = await ref.read(photoPickerProvider).pick();
  } on AppException {
    onUnreadable();
    return false;
  }
  if (path == null) return false;
  return use(ChosenPhoto(path, replaces: replaces));
}
