import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';

// App screens
import 'views/onboarding.dart';
import 'views/login.dart';
import 'views/dashboard.dart';
import 'views/workouts.dart';
import 'views/nutrition.dart';
import 'views/progress.dart';
import 'views/set_goals.dart';
import 'views/track_progress.dart';
import 'views/custom_program.dart';
import 'views/trainer_feedback.dart';
import 'views/SignUpScreen.dart';
import 'views/onboarding_questions.dart';
import 'views/AgreementScreen.dart';
import 'views/pricing.dart';

// Admin
import 'admin/admin_dashboard.dart';

// Coach
import 'views/coach_inbox.dart';
// (Coach chat screen will be pushed with Navigator from the inbox,
// no need to register a named route for it unless you want to.)

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static const Color _brandBlue = Color(0xFF1877F2); // app accent
  static const Color _scaffold = Color(0xFFEAF2FD);  // soft blue bg

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: _brandBlue,
      brightness: Brightness.light,
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GoalFit',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: _scaffold,

        // AppBar: bold, blue gradient handled inside pages; fallback solid blue here
        appBarTheme: const AppBarTheme(
          elevation: 0,
          backgroundColor: _brandBlue,
          foregroundColor: Colors.white,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 22,
            letterSpacing: 0.2,
          ),
          iconTheme: IconThemeData(color: Colors.white),
        ),

        // Inputs: rounded + filled by default
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide(color: _brandBlue, width: 1.6),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),

        // Buttons: rounded, comfy padding
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _brandBlue,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          ),
        ),

        // Smoother default transitions
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {
            TargetPlatform.android: CupertinoPageTransitionsBuilder(),
            TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
            TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
            TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          },
        ),
      ),

      initialRoute: '/onboarding',
      routes: {
        '/onboarding': (context) => OnboardingScreen(),
        '/login': (context) => LoginScreen(),
        '/dashboard': (context) => DashboardScreen(),
        '/workouts': (context) => WorkoutsScreen(),
        '/nutrition': (context) => NutritionScreen(),
        '/progress': (context) => ProgressScreen(),
        '/set_goals': (context) => SetGoalsScreen(),
        '/WorkOutGuides': (context) => WorkoutsGuideScreen(),
        '/custom_program': (context) => CustomProgramScreen(),
        '/trainer_feedback': (context) => TrainerFeedbackScreen(),
        '/signup': (context) => SignUpScreen(),
        '/onboarding_questions': (context) => OnboardingQuestionsScreen(),
        '/agreement': (context) => AgreementScreen(),
        '/pricing': (context) => PricingScreen(),

        '/admin': (context) => const AdminDashboard(),

        // Coach home (inbox)
        '/coach': (context) =>  CoachInboxScreen(),
      },
    );
  }
}
