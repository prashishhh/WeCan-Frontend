import 'package:material_ui/material_ui.dart';

/// Builds a card around a photo, and builds it again without one when the
/// picture cannot be loaded. A card then looks as it does for something
/// that never had a photo, instead of showing a hole.
class PhotoOr extends StatefulWidget {
  const PhotoOr({required this.source, required this.builder, super.key});

  /// Null when there is no photo.
  final String? source;

  /// Gets the photo to show, or null for the look without one. Whatever
  /// shows the photo calls `onFailed` when it does not load.
  final Widget Function(
    BuildContext context,
    String? photo,
    VoidCallback onFailed,
  )
  builder;

  @override
  State<PhotoOr> createState() => _PhotoOrState();
}

class _PhotoOrState extends State<PhotoOr> {
  /// The link that failed. A new link for the same picture is tried again.
  String? _failed;

  @override
  Widget build(BuildContext context) {
    final source = widget.source;
    return widget.builder(context, source == _failed ? null : source, () {
      if (mounted) setState(() => _failed = source);
    });
  }
}
