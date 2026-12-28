import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/auth/domain/app_user.dart';
import '../features/auth/presentation/auth_screen.dart';
import '../features/auth/presentation/auth_state.dart';
import '../features/courses/presentation/course_screen.dart';
import '../features/courses/presentation/explore_screen.dart';
import '../features/courses/presentation/my_learning_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/lesson/presentation/lesson_screen.dart';
import '../features/profile/presentation/profile_screen.dart';
import 'bottom_nav_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  // The router is created once; this tells it to re-check who is logged in.
  final auth = ValueNotifier<AsyncValue<AppUser?>>(const AsyncLoading());
  ref.listen(
    currentUserProvider,
    (_, next) => auth.value = next,
    fireImmediately: true,
  );

  final router = GoRouter(
    initialLocation: '/splash',
    refreshListenable: auth,
    redirect: (_, state) {
      final path = state.matchedLocation;
      if (auth.value.isLoading) return path == '/splash' ? null : '/splash';
      final onAuthPage = path == '/login' || path == '/register';
      if (auth.value.value == null) return onAuthPage ? null : '/login';
      return onAuthPage || path == '/splash' ? '/home' : null;
    },
    routes: [
      GoRoute(
        path: '/splash',
        builder: (_, _) =>
            const Scaffold(body: Center(child: CircularProgressIndicator())),
      ),
      GoRoute(
        path: '/login',
        builder: (context, _) => AuthScreen(
          key: const ValueKey('login'),
          register: false,
          onSwitchMode: () => context.go('/register'),
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, _) => AuthScreen(
          key: const ValueKey('register'),
          register: true,
          onSwitchMode: () => context.go('/login'),
        ),
      ),
      GoRoute(
        path: '/course/:id',
        builder: (_, state) => CourseScreen(id: state.pathParameters['id']!),
      ),
      GoRoute(
        path: '/lesson/:id',
        builder: (_, state) => LessonScreen(id: state.pathParameters['id']!),
      ),
      StatefulShellRoute.indexedStack(
        builder: (_, _, shell) => BottomNavScreen(shell: shell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(path: '/home', builder: (_, _) => const HomeScreen()),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/learning',
                builder: (_, _) => const MyLearningScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/explore',
                builder: (_, _) => const ExploreScreen(),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: '/profile',
                builder: (_, _) => const ProfileScreen(),
              ),
            ],
          ),
        ],
      ),
    ],
  );
  ref.onDispose(() {
    router.dispose();
    auth.dispose();
  });
  return router;
});
