// THROWAWAY — visual verification and store screenshots only, not part of the
// app. Mounts the real screens with fake data, without a session or an API.
//
//   ?club=owest|ryze|kode   the club's brand (default owest)
//   ?screen=login|home|tasks|profile|detail   (default home)
//   ?id=demo-1              the checklist for screen=detail
//   ?lang=ar                Arabic, right to left
//
// Web builds take no --flavor, so the club comes from ?club (debugTenant, as
// the tests set it). Store screenshots: store-release/README.md.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'data/fixtures.dart';
import 'data/providers.dart';
import 'features/assignments/detail_screen.dart';
import 'features/assignments/list_screen.dart';
import 'features/auth/login_screen.dart';
import 'features/home/home_screen.dart';
import 'features/splash_handoff.dart';
import 'features/profile/profile_screen.dart';
import 'l10n/app_localizations.dart';
import 'models/club_zone.dart';
import 'models/profile.dart';
import 'tenant.dart';
import 'theme.dart';
import 'widgets/app_nav_bar.dart';

const _fakeProfile = Profile(
  id: 'preview',
  name: 'Ahmed Hassan',
  phone: '+201000000000',
  role: 'cleaner',
  locale: 'en',
  active: true,
  mustChangePassword: false,
);

void main() {
  final q = Uri.base.queryParameters;
  // No splash hand-off: a screenshot should show the settled screen.
  splashHandoffPlayed = true;
  // ignore: invalid_use_of_visible_for_testing_member
  debugTenant = Tenant.values.firstWhere(
    (t) => t.name == q['club'],
    orElse: () => Tenant.owest,
  );
  final start = switch (q['screen']) {
    'login' => '/login',
    'tasks' => '/tasks',
    'profile' => '/profile',
    'detail' => '/tasks/${q['id'] ?? 'demo-1'}',
    _ => '/home',
  };

  final router = GoRouter(
    initialLocation: start,
    routes: [
      GoRoute(path: '/login', builder: (c, s) => const LoginScreen()),
      StatefulShellRoute.indexedStack(
        builder: (context, state, shell) => Scaffold(
          backgroundColor: AppColors.paper,
          extendBody: true,
          body: shell,
          bottomNavigationBar: AppNavBar(shell: shell),
        ),
        branches: [
          StatefulShellBranch(routes: [
            GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/tasks', builder: (c, s) => const TasksListScreen()),
          ]),
          StatefulShellBranch(routes: [
            GoRoute(path: '/profile', builder: (c, s) => const ProfileScreen()),
          ]),
        ],
      ),
      GoRoute(
        path: '/tasks/:id',
        builder: (c, s) =>
            TaskDetailScreen(assignmentId: s.pathParameters['id']!),
      ),
    ],
  );

  runApp(
    ProviderScope(
      overrides: [
        currentProfileProvider.overrideWith((ref) async => _fakeProfile),
        myAssignmentsProvider.overrideWith((ref) async => demoAssignments()),
        outboxCountProvider.overrideWith((ref) => 0),
        clubZoneProvider.overrideWith((ref) async => const NoZone()),
      ],
      child: MaterialApp.router(
        debugShowCheckedModeBanner: false,
        routerConfig: router,
        theme: buildTheme(),
        locale: q['lang'] == 'ar' ? const Locale('ar') : const Locale('en'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
      ),
    ),
  );
}
