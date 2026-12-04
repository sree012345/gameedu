import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:game_edu/common/theme/app_palette.dart';
import 'package:game_edu/core/enum/dashboard_tap_enum.dart';
import 'package:game_edu/core/routes/router.dart';
import 'package:game_edu/core/routes/router_path.dart';
import 'package:game_edu/init_dependencies.dart';
import 'package:game_edu/student_module/classes/dev/classes_seed_button.dart';
import 'package:game_edu/student_module/classes/presentation/classes_tab.dart';
import 'package:game_edu/student_module/community/presentation/common/community_list_screen.dart';
import 'package:game_edu/student_module/events/presentation/events_tab.dart';
import 'package:game_edu/student_module/profile/presentation/my_profile_page.dart';

import '../bloc/dashboard_bloc.dart';
import 'views/home_tab.dart';
import 'widgets/dashboard_bottom_nav.dart';
import 'widgets/dashboard_drawer.dart';
import 'widgets/dashboard_header.dart';
import 'widgets/logout_dialog.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key, this.initialTab = DashboardTab.home});

  final DashboardTab initialTab;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<DashboardBloc>(
      create: (_) => serviceLocator<DashboardBloc>()..add(const DashboardStarted()),
      child: _DashboardView(initialTab: initialTab),
    );
  }
}

class _DashboardView extends StatefulWidget {
  const _DashboardView({required this.initialTab});

  final DashboardTab initialTab;

  @override
  State<_DashboardView> createState() => _DashboardViewState();
}

class _DashboardViewState extends State<_DashboardView> {
  final _navigatorKey = GlobalKey<NavigatorState>();

  Route<dynamic> _route(RouteSettings settings) {
    final tab = DashboardTab.fromRoute(settings.name);
    if (tab == null) return AppRouter.onGenerateRoute(settings);

    return PageRouteBuilder<void>(
      settings: RouteSettings(name: tab.route, arguments: settings.arguments),
      transitionDuration: Duration.zero,
      reverseTransitionDuration: Duration.zero,
      pageBuilder: (_, __, ___) => _TabScreen(tab: tab),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<DashboardBloc, DashboardState>(
          listenWhen: (previous, next) =>
              previous.status != next.status && next.status == DashboardStatus.loggedOut,
          listener: (context, _) {
            Navigator.of(context, rootNavigator: true)
                .pushNamedAndRemoveUntil(RouterPath.loginStep, (_) => false);
          },
        ),
        BlocListener<DashboardBloc, DashboardState>(
          listenWhen: (previous, next) =>
              next.message != null && previous.message != next.message,
          listener: (context, state) {
            ScaffoldMessenger.of(context)
              ..hideCurrentSnackBar()
              ..showSnackBar(SnackBar(
                content: Text(state.message!),
                behavior: SnackBarBehavior.floating,
                backgroundColor: AppPalette.authTextPrimaryColor,
              ));
          },
        ),
      ],
      child: Stack(
        fit: StackFit.expand,
        children: [
          NavigatorPopHandler<Object?>(
            onPopWithResult: (result) {
              final navigator = _navigatorKey.currentState;
              if (navigator != null && navigator.canPop()) {
                navigator.pop(result);
              }
            },
            child: Navigator(
              key: _navigatorKey,
              onGenerateInitialRoutes: (_, __) => [
                _route(const RouteSettings(name: RouterPath.home)),
                if (widget.initialTab != DashboardTab.home)
                  _route(RouteSettings(name: widget.initialTab.route)),
              ],
              onGenerateRoute: _route,
            ),
          ),
          BlocBuilder<DashboardBloc, DashboardState>(
            buildWhen: (previous, next) => previous.status != next.status,
            builder: (_, state) {
              if (state.status != DashboardStatus.loggingOut) {
                return const SizedBox.shrink();
              }
              return Stack(
                fit: StackFit.expand,
                children: [
                  ModalBarrier(
                    dismissible: false,
                    color: AppPalette.authTextPrimaryColor.withValues(alpha: 0.35),
                  ),
                  const Center(child: CircularProgressIndicator(color: AppPalette.white)),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _TabScreen extends StatelessWidget {
  const _TabScreen({required this.tab});

  final DashboardTab tab;

  void _selectTab(BuildContext context, DashboardTab next) {
    if (next == tab) return;
    final navigator = Navigator.of(context);
    if (next == DashboardTab.home) {
      navigator.popUntil(ModalRoute.withName(RouterPath.home));
    } else if (tab == DashboardTab.home) {
      navigator.pushNamed(next.route);
    } else {
      navigator.pushReplacementNamed(next.route);
    }
  }

  void _openRoute(BuildContext context, String route) {
    final next = DashboardTab.fromRoute(route);
    if (next != null) {
      _selectTab(context, next);
    } else {
      Navigator.of(context, rootNavigator: true).pushNamed(route);
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DashboardBloc, DashboardState>(
      listenWhen: (previous, next) =>
          next.route != null && previous.route != next.route,
      listener: (context, state) {
        if (ModalRoute.of(context)?.isCurrent == true) {
          _openRoute(context, state.route!);
        }
      },
      child: Scaffold(
        drawer: DashboardDrawer(
          currentTab: tab,
          onTabSelected: (next) => _selectTab(context, next),
          onPageSelected: (route) => _openRoute(context, route),
          onLogout: () => confirmLogout(context),
        ),
        bottomNavigationBar: DashboardBottomNav(
          currentTab: tab,
          onChanged: (next) => _selectTab(context, next),
        ),
        body: Column(
          children: [
            DashboardHeader(
              title: tab.title,
              onBellTap: () => _openRoute(context, RouterPath.notification),
            ),
            Expanded(
              child: switch (tab) {
                DashboardTab.home => HomeTab(),
                DashboardTab.classes => ClassesTab(),
                DashboardTab.events => EventsTab(),
                DashboardTab.community => CommunityListScreen(),
                DashboardTab.profile => ClassesSeedButton(),
              },
            ),
          ],
        ),
      ),
    );
  }
}
