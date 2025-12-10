import 'package:bakan_app/core/config/env.dart';
import 'package:bakan_app/core/router/app_router.dart';
import 'package:bakan_app/core/theme/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Supabase
  // Initialize Supabase
  await Supabase.initialize(
    url: Env.supabaseUrl,
    anonKey: Env.supabaseAnonKey,
  );

  runApp(const ProviderScope(child: BakanApp()));
}

class BakanApp extends ConsumerWidget {
  const BakanApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'Bakan',
      debugShowCheckedModeBanner: false,
      theme: BakanTheme.lightTheme,
      routerConfig: appRouter,
    );
  }
}
