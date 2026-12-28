import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/sync/sync_controller.dart';
import 'router.dart';
import 'theme.dart';

class BornoLearnApp extends ConsumerStatefulWidget {
  const BornoLearnApp({super.key});

  @override
  ConsumerState<BornoLearnApp> createState() => _BornoLearnAppState();
}

class _BornoLearnAppState extends ConsumerState<BornoLearnApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  late final StreamSubscription<String> _refusals;

  @override
  void initState() {
    super.initState();
    // Sync runs in the background, so its messages can arrive on any screen.
    _refusals = ref
        .read(syncEngineProvider)
        .refusals
        .listen(
          (message) => _messenger.currentState?.showSnackBar(
            SnackBar(content: Text(message)),
          ),
        );
  }

  @override
  void dispose() {
    _refusals.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(syncLifecycleProvider);
    return MaterialApp.router(
      scaffoldMessengerKey: _messenger,
      title: 'Borno Learn',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
