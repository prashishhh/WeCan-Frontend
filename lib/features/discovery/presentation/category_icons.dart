import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/features/discovery/domain/choice.dart';

/// The icon that stands in for a missing picture of a place. Codes come from
/// the backend's `GET /places/categories`; a new one gets the pin.
AppIcons placeCategoryIcon(Choice category) => switch (category.code) {
  'attraction' => AppIcons.bankFilled,
  'cafe' => AppIcons.coffeeFilled,
  'community-centre' => AppIcons.hallFilled,
  'coworking' => AppIcons.laptopFilled,
  'culture' => AppIcons.paletteFilled,
  'fitness' => AppIcons.barbellFilled,
  'library' => AppIcons.booksFilled,
  'park' => AppIcons.treeFilled,
  'restaurant' => AppIcons.foodFilled,
  'shopping' => AppIcons.basketFilled,
  'sports' => AppIcons.footballFilled,
  'viewpoint' => AppIcons.mountainsFilled,
  _ => AppIcons.places,
};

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
