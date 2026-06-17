import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import '../config/theme/app_theme.dart';
import '../app/di/injection_container.dart';
import '../data/services/sync_service.dart';
import '../Providers/auth_provider.dart';
import '../Providers/workout_provider.dart';
import '../Providers/custom_exercises_provider.dart';
import '../Providers/workout_template_provider.dart';
import '../presentation/Screens/splash_screen.dart';

class GymTrackApp extends StatelessWidget {
  const GymTrackApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<SyncService>.value(
          value: sl<SyncService>(),
        ),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => WorkoutProvider()),
        ChangeNotifierProvider(create: (_) => CustomExercisesProvider()),
        ChangeNotifierProvider(create: (_) => WorkoutTemplateProvider()),
      ],
      child: MaterialApp(
        title: 'GymTrack',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        locale: const Locale('ar', 'EG'),
        supportedLocales: const [
          Locale('ar', 'EG'),
          Locale('ar'),
          Locale('en', 'US'),
        ],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        builder: (context, child) {
          return Directionality(
            textDirection: TextDirection.rtl,
            child: MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.0),
              ),
              child: child!,
            ),
          );
        },
        home: const SplashScreen(),
      ),
    );
  }
}