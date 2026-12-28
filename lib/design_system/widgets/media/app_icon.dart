import 'package:flutter_svg/flutter_svg.dart';
import 'package:material_ui/material_ui.dart';

/// The app's icons: Phosphor, bundled as vectors in `assets/icons/phosphor`.
/// Outlines are for controls, filled ones for a chosen tab and for a card
/// without a picture.
enum AppIcons {
  back('arrow-left'),
  bell('bell'),
  block('prohibit'),
  bookmark('bookmark-simple'),
  bookmarkFilled('bookmark-simple-fill'),
  check('check-bold'),
  chevronDown('caret-down'),
  chevronRight('caret-right-bold'),
  close('x-bold'),
  more('dots-three-bold'),
  offline('wifi-slash'),
  person('user-circle'),
  problem('warning-circle'),
  report('flag'),
  search('magnifying-glass'),

  activities('person-simple-walk'),
  events('calendar-star'),
  places('map-pin'),
  opportunities('hand-heart'),

  home('house'),
  homeFilled('house-fill'),
  people('users'),
  peopleFilled('users-fill'),
  plans('calendar-dots'),
  plansFilled('calendar-dots-fill'),
  communities('users-three'),
  communitiesFilled('users-three-fill'),
  chats('chat-circle'),
  chatsFilled('chat-circle-fill'),

  bankFilled('bank-fill'),
  barbellFilled('barbell-fill'),
  basketFilled('basket-fill'),
  bicycleFilled('bicycle-fill'),
  binocularsFilled('binoculars-fill'),
  booksFilled('books-fill'),
  coffeeFilled('coffee-fill'),
  filmFilled('film-slate-fill'),
  foodFilled('fork-knife-fill'),
  footballFilled('soccer-ball-fill'),
  handFilled('hand-heart-fill'),
  hallFilled('house-line-fill'),
  languageFilled('translate-fill'),
  laptopFilled('laptop-fill'),
  mountainsFilled('mountains-fill'),
  musicFilled('music-notes-fill'),
  paletteFilled('palette-fill'),
  puzzleFilled('puzzle-piece-fill'),
  runnerFilled('person-simple-run-fill'),
  treeFilled('tree-fill');

  const AppIcons(this._file);

  final String _file;

  String get asset => 'assets/icons/phosphor/$_file.svg';
}

/// One icon in the surrounding icon colour. Decorative: the control around
/// it carries the label for screen readers.
class AppIcon extends StatelessWidget {
  const AppIcon(this.icon, {this.size = 24, this.color, super.key});

  final AppIcons icon;
  final double size;
  final Color? color;

  @override
  Widget build(BuildContext context) => SvgPicture.asset(
    icon.asset,
    width: size,
    height: size,
    excludeFromSemantics: true,
    colorFilter: ColorFilter.mode(
      color ??
          IconTheme.of(context).color ??
          Theme.of(context).colorScheme.onSurface,
      BlendMode.srcIn,
    ),
  );
}
