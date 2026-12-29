import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:we_can/core/errors/app_exception.dart';
import 'package:we_can/core/errors/app_failure.dart';

/// Lets the person choose one of their photos.
abstract interface class PhotoPicker {
  /// Returns the path of a copy that belongs to the app, or null when the
  /// person chose none. Throws an [AppException] when the photo cannot be
  /// read.
  Future<String?> pick();
}

/// Supplies the photo picker.
final photoPickerProvider = Provider<PhotoPicker>(
  (ref) => SystemPhotoPicker(ImagePicker()),
);

/// The phone's own picker. The app gets the one photo that was chosen and
/// never sees the others, so it needs no permission, see decision 0007.
final class SystemPhotoPicker implements PhotoPicker {
  const SystemPhotoPicker(this._picker);

  final ImagePicker _picker;

  /// Sharp on any phone, and well below what the backend takes.
  static const _longestSide = 2400.0;
  static const _quality = 90;

  @override
  Future<String?> pick() async {
    try {
      final photo = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: _longestSide,
        maxHeight: _longestSide,
        imageQuality: _quality,
        // The full metadata holds where it was taken, and would need
        // access to the whole library.
        requestFullMetadata: false,
      );
      return photo?.path;
    } on PlatformException catch (_, stack) {
      // What the platform says can name the file, so it is left out.
      Error.throwWithStackTrace(
        const AppException(AppFailure.validation, code: 'photo_not_readable'),
        stack,
      );
    }
  }
}
