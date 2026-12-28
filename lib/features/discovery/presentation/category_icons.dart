import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/choice.dart';

/// The icon for a community without a cover. Codes come from the backend's
/// `GET /discovery/categories`; a new one gets the group of people.
AppIcons interestCategoryIcon(Choice category) => switch (category.code) {
  'arts-and-culture' => AppIcons.paletteFilled,
  'board-games' => AppIcons.puzzleFilled,
  'coffee-and-tea' => AppIcons.coffeeFilled,
  'cycling' => AppIcons.bicycleFilled,
  'food' => AppIcons.foodFilled,
  'hiking-and-trekking' => AppIcons.mountainsFilled,
  'language-practice' => AppIcons.languageFilled,
  'movies' => AppIcons.filmFilled,
  'music' => AppIcons.musicFilled,
  'sightseeing' => AppIcons.binocularsFilled,
  'sports' => AppIcons.footballFilled,
  'studying' => AppIcons.booksFilled,
  'volunteering' => AppIcons.handFilled,
  'walking-and-running' => AppIcons.runnerFilled,
  _ => AppIcons.communitiesFilled,
};

/// The icon for an opportunity, which has a shorter list of categories of
/// its own.
AppIcons opportunityCategoryIcon(Choice category) => switch (category.code) {
  'creative-partnership' => AppIcons.paletteFilled,
  'project-collaboration' => AppIcons.puzzleFilled,
  'skill-exchange' => AppIcons.languageFilled,
  'study' => AppIcons.booksFilled,
  'volunteering' => AppIcons.handFilled,
  _ => AppIcons.communitiesFilled,
};
