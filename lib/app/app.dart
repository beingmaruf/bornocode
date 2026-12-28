import 'package:bornocode_task/app/app_messages.dart';
import 'package:bornocode_task/app/router.dart';
import 'package:bornocode_task/app/theme.dart';
import 'package:bornocode_task/core/sync/sync_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BornoLearnApp extends ConsumerWidget {
  const BornoLearnApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(syncLifecycleProvider);
    ref.watch(appMessagesProvider);
    return MaterialApp.router(
      scaffoldMessengerKey: ref.watch(messengerKeyProvider),
      title: 'Borno Learn',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      routerConfig: ref.watch(routerProvider),
    );
  }
}
