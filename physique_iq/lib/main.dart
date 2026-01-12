import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import 'shared/theme/app_theme.dart';
import 'features/dashboard/providers/dashboard_metrics_provider.dart';
import 'features/auth/providers/user_provider.dart';
import 'features/workout/providers/workout_provider.dart';
import 'features/exercises/providers/exercise_provider.dart';
import 'features/health/providers/cardio_provider.dart';
import 'features/auth/screens/onboarding_screen.dart';
import 'features/auth/screens/login_screen.dart';
import 'features/dashboard/screens/home_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Firebase

await Firebase.initializeApp(
  options: DefaultFirebaseOptions.currentPlatform,
);

  // Enable Firestore offline persistence (queues writes when offline, syncs when back online)
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
    cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
  );
  
  // Set system UI overlay style
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: AppTheme.background,
  ));

  runApp(const PhysiqueIQApp());
}

class PhysiqueIQApp extends StatelessWidget {
  const PhysiqueIQApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
        ChangeNotifierProvider(create: (_) => ExerciseProvider()),
        ChangeNotifierProvider(create: (_) => WorkoutProvider()),
        ChangeNotifierProvider(create: (_) => CardioProvider()),
        ChangeNotifierProxyProvider<WorkoutProvider, DashboardMetricsProvider>(
          create: (context) => DashboardMetricsProvider(
            workoutProvider: context.read<WorkoutProvider>(),
          ),
          update: (context, workoutProvider, previous) => 
               previous ?? DashboardMetricsProvider(workoutProvider: workoutProvider),
        ),
      ],
      child: MaterialApp(
        title: 'PhysiqueIQ',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const AuthWrapper(),
        routes: {
          '/login': (context) => const LoginScreen(),
          '/onboarding': (context) => const OnboardingScreen(),
          '/home': (context) => const HomeScreen(),
        },
      ),
    );
  }
}

/// Wrapper that listens to auth state and routes accordingly
class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        // Show loading while checking auth state
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const _SplashScreen();
        }

        // User is signed in
        if (snapshot.hasData) {
          return const AppRoot();
        }

        // User is not signed in - show login screen
        return const LoginScreen();
      },
    );
  }
}

class _SplashScreen extends StatelessWidget {
  const _SplashScreen();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0F1020), AppTheme.background],
          ),
        ),
        child: const Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.fitness_center, size: 64, color: AppTheme.primary),
              SizedBox(height: 24),
              Text(
                'PhysiqueIQ',
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primary,
                ),
              ),
              SizedBox(height: 16),
              CircularProgressIndicator(color: AppTheme.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class AppRoot extends StatefulWidget {
  const AppRoot({super.key});

  @override
  State<AppRoot> createState() => _AppRootState();
}

class _AppRootState extends State<AppRoot> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    final userProvider = context.read<UserProvider>();
    final exerciseProvider = context.read<ExerciseProvider>();
    
    await userProvider.loadUserProfile();
    await exerciseProvider.loadExercises();
    
    setState(() {
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const _SplashScreen();
    }

    final userProvider = context.watch<UserProvider>();
    
    // Check if user needs onboarding
    if (userProvider.userProfile == null) {
      return const OnboardingScreen();
    }
    
    return const HomeScreen();
  }
}
