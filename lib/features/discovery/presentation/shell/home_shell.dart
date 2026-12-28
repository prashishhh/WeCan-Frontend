import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:we_can/core/localization/generated/app_localizations.dart';
import 'package:we_can/design_system/tokens/app_motion.dart';
import 'package:we_can/design_system/widgets/feedback/message_view.dart';
import 'package:we_can/design_system/widgets/media/app_icon.dart';
import 'package:we_can/design_system/widgets/navigation/app_tab_bar.dart';
import 'package:we_can/features/discovery/presentation/home/home_controller.dart';
import 'package:we_can/features/discovery/presentation/home/home_destination.dart';
import 'package:we_can/features/discovery/presentation/home/home_page.dart';

/// The tabs of the signed-in app, in their order.
enum HomeTab { home, people, plans, communities, chats }

/// The signed-in app: a page for each tab over one bottom bar. A tab whose
/// feature is switched off is left out.
class HomeShell extends ConsumerStatefulWidget {
  const HomeShell({
    required this.onOpen,
    required this.onSessionEnded,
    super.key,
  });

  /// Opens a screen over the tabs.
  final ValueChanged<HomeDestination> onOpen;

  /// Called when the server no longer accepts the session.
  final VoidCallback onSessionEnded;

  @override
  ConsumerState<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends ConsumerState<HomeShell> {
  final _homeScroll = ScrollController();
  var _tab = HomeTab.home;

  @override
  void dispose() {
    _homeScroll.dispose();
    super.dispose();
  }

  void _select(HomeTab tab) {
    if (tab == _tab) {
      if (tab == HomeTab.home) _scrollHomeToTop();
      return;
    }
    setState(() => _tab = tab);
  }

  void _scrollHomeToTop() {
    if (!_homeScroll.hasClients) return;
    if (AppMotion.reduced(context)) {
      _homeScroll.jumpTo(0);
    } else {
      _homeScroll.animateTo(
        0,
        duration: AppMotion.slow,
        curve: AppMotion.standard,
      );
    }
  }

  /// Places that have their own tab open there instead of over it.
  void _open(HomeDestination destination) => switch (destination) {
    SectionDestination(section: HomeSection.people) => _select(HomeTab.people),
    SectionDestination(section: HomeSection.communities) => _select(
      HomeTab.communities,
    ),
    PlansDestination() => _select(HomeTab.plans),
    _ => widget.onOpen(destination),
  };

  @override
  Widget build(BuildContext context) {
    // Until the page has loaded, nothing says that a feature is off.
    final (hidePeople, hideCommunities) = ref.watch(
      homeControllerProvider.select((state) {
        final home = state.value?.home;
        return (
          home != null && home.people == null,
          home != null && home.communities == null,
        );
      }),
    );
    final tabs = [
      for (final tab in HomeTab.values)
        if (!(tab == HomeTab.people && hidePeople) &&
            !(tab == HomeTab.communities && hideCommunities))
          tab,
    ];
    final current = tabs.contains(_tab) ? _tab : HomeTab.home;
    final strings = AppLocalizations.of(context);
    return PopScope(
      // Android's back button returns to Home before it leaves the app.
      canPop: current == HomeTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _select(HomeTab.home);
      },
      child: Scaffold(
        body: Stack(
          fit: StackFit.expand,
          children: [
            // Kept alive, so Home is where it was when coming back to it.
            Offstage(
              offstage: current != HomeTab.home,
              child: TickerMode(
                enabled: current == HomeTab.home,
                child: HomePage(
                  scrollController: _homeScroll,
                  onOpen: _open,
                  onSessionEnded: widget.onSessionEnded,
                ),
              ),
            ),
            if (current != HomeTab.home)
              SafeArea(
                child: MessageView(
                  key: ValueKey(current),
                  icon: _look(current, strings).icon,
                  title: _look(current, strings).label,
                  message: strings.comingSoonBody,
                ),
              ),
          ],
        ),
        bottomNavigationBar: AppTabBar(
          tabs: [for (final tab in tabs) _look(tab, strings)],
          current: tabs.indexOf(current),
          onSelect: (index) => _select(tabs[index]),
        ),
      ),
    );
  }

  static AppTab _look(HomeTab tab, AppLocalizations strings) => switch (tab) {
    HomeTab.home => (
      icon: AppIcons.home,
      selectedIcon: AppIcons.homeFilled,
      label: strings.tabHome,
    ),
    HomeTab.people => (
      icon: AppIcons.people,
      selectedIcon: AppIcons.peopleFilled,
      label: strings.tabPeople,
    ),
    HomeTab.plans => (
      icon: AppIcons.plans,
      selectedIcon: AppIcons.plansFilled,
      label: strings.tabPlans,
    ),
    HomeTab.communities => (
      icon: AppIcons.communities,
      selectedIcon: AppIcons.communitiesFilled,
      label: strings.tabCommunities,
    ),
    HomeTab.chats => (
      icon: AppIcons.chats,
      selectedIcon: AppIcons.chatsFilled,
      label: strings.tabChats,
    ),
  };
}
