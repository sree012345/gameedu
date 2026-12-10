import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:game_edu/core/enum/dashboard_tap_enum.dart';
import 'package:game_edu/main.dart';
import 'package:game_edu/student_module/auth/presentation/login_page.dart';
import 'package:game_edu/student_module/contact/presentation/contact_us_page.dart';
import 'package:game_edu/student_module/create_profile/presentation/create_profile_page.dart';
import 'package:game_edu/student_module/dashboard/presentation/coming_soon_page.dart';
import 'package:game_edu/student_module/dashboard/presentation/dashboard_page.dart';
import 'package:game_edu/student_module/faculty/view/faculty_list_screen.dart';
import 'package:game_edu/student_module/faq/presentation/faq_page.dart';
import 'package:game_edu/student_module/notifications/presentation/pages/notifications_page.dart';
import 'package:game_edu/student_module/profile/presentation/edit_profile_page.dart';
import 'package:game_edu/student_module/splash/presentation/splash_page.dart';
import 'package:game_edu/student_module/student_listing/view/student_listing_screen.dart';
import 'router_path.dart';

final RouteObserver<PageRoute> routeObserver = RouteObserver<PageRoute>();

class AppRouter {
  AppRouter._();

  static bool isTermsRoute = false;
  static bool isResetPasswordRoute = false;
  static bool isLoginRoute = false;
  static bool isAdminLoginRoute = false;

  static const _publicRoutes = {
    RouterPath.splash, RouterPath.authWrapper, RouterPath.loginStep, RouterPath.welcome,
  };

  static const _comingSoonRoutes = {
    RouterPath.careers: 'Careers',
    RouterPath.myLearning: 'My Learning',
    RouterPath.helpSupport: 'Help & Support',
    RouterPath.aboutApp: 'About Game Edu',
    RouterPath.assignments: 'Assignments',
    RouterPath.resources: 'Resources',
    RouterPath.message: 'Chat',
  };

  static Route<dynamic> onGenerateRoute(RouteSettings settings) {
    final path = Uri.parse(settings.name ?? RouterPath.splash).path;
    final signedIn = FirebaseAuth.instance.currentUser != null;

    if (!signedIn && !_publicRoutes.contains(path)) {
      return _material(settings, const LoginPage(), RouterPath.loginStep);
    }

    final tab = DashboardTab.fromRoute(path);
    if (tab != null) {
      return _material(settings, DashboardPage(initialTab: tab), tab.route);
    }

    final title = _comingSoonRoutes[path];
    if (title != null) {
      return _material(settings, ComingSoonPage(title: title), path);
    }

    final page = switch (path) {
      RouterPath.splash => const SplashPage(),
      RouterPath.authWrapper => const AuthWrapper(),
      RouterPath.loginStep || RouterPath.welcome => const LoginPage(),
      RouterPath.createProfile => const CreateProfilePage(),
      RouterPath.editProfile => const EditProfilePage(),
      RouterPath.notification => const NotificationsPage(),
      RouterPath.faq => const FaqPage(),
      RouterPath.contactUs => const ContactUsPage(),
      RouterPath.faculty => const FacultyListScreen(),
      RouterPath.studentListingScreen=>const StudentListingScreen(),
      _ => const _NotFoundPage(),
    };
    return _material(settings, page, path);
  }

  static MaterialPageRoute<dynamic> _material(
    RouteSettings incoming, Widget child, String name,
  ) {
    updateNotificationPermission(name);
    return MaterialPageRoute<dynamic>(
      builder: (_) => child,
      settings: RouteSettings(name: name, arguments: incoming.arguments),
    );
  }
}

class _NotFoundPage extends StatelessWidget {
  const _NotFoundPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('404', style: TextStyle(fontSize: 48, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            const Text('Page not found'),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => Navigator.of(context, rootNavigator: true)
                  .pushNamedAndRemoveUntil(RouterPath.splash, (route) => false),
              child: const Text('Go to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

class NotificationRouteGuard {
  static bool allowForegroundNotification = false;
}

void updateNotificationPermission(String path) {
  NotificationRouteGuard.allowForegroundNotification =
      !{RouterPath.welcome, RouterPath.loginStep, RouterPath.splash, RouterPath.authWrapper}
          .contains(path);
}
