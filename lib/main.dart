import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'utils/constants.dart';
import 'services/database_service.dart';
import 'services/connectivity_service.dart';
import 'services/time_service.dart';
import 'services/version_check_service.dart';
import 'screens/login_screen.dart';
import 'screens/main_scaffold.dart';
import 'screens/gallery_screen.dart';
import 'screens/mode_selection_screen.dart';
import 'screens/simple_setup_screen.dart';
import 'screens/simple_camera_scaffold.dart';
import 'screens/settings_screen.dart';
import 'screens/update_required_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Lock app orientation to Portrait only
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  final String? initialRoute;
  const MyApp({super.key, this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      initialRoute: initialRoute,
      home: initialRoute == null ? const SplashScreen() : null,
      title: AppConstants.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.light,
        primaryColor: AppColors.primary,
        scaffoldBackgroundColor: AppColors.background,
        cardColor: AppColors.surface,
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme).apply(
          bodyColor: AppColors.textPrimary,
          displayColor: AppColors.textPrimary,
        ),
        appBarTheme: AppBarTheme(
          backgroundColor: AppColors.primary,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: GoogleFonts.outfit(
            fontSize: 20,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
          iconTheme: const IconThemeData(color: Colors.white),
        ),
        colorScheme: ColorScheme.light(
          primary: AppColors.primary,
          secondary: AppColors.accent,
          surface: AppColors.surface,
          error: AppColors.error,
        ),
      ),
      routes: {
        '/login': (context) => const LoginScreen(),
        '/home': (context) => const MainScaffold(),
        '/gallery': (context) => const GalleryScreen(),
        '/mode-select': (context) => const ModeSelectionScreen(),
        '/simple-setup': (context) => const SimpleSetupScreen(),
        '/simple-camera': (context) => const SimpleCameraScaffold(),
        '/settings': (context) => const SettingsScreen(),
        '/update-required': (context) => const UpdateRequiredScreen(),
      },
    );
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _textOpacity;
  late Animation<double> _dotOpacity;

  @override
  void initState() {
    super.initState();

    // Limit memory image cache to 80MB to optimize gallery scrolling performance
    PaintingBinding.instance.imageCache.maximumSizeBytes = 80 * 1024 * 1024;

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );

    _textOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.0, 0.4, curve: Curves.easeOut),
      ),
    );

    _dotOpacity = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _animController,
        curve: const Interval(0.3, 0.7, curve: Curves.easeOut),
      ),
    );

    _animController.forward();

    _initializeApp();
  }

  Future<void> _initializeApp() async {
    // Run all async initialization in parallel
    await Future.wait([
      DatabaseService().database,
      TimeService.initialize(),
    ]);
    ConnectivityService().initialize();

    // Version gate: block outdated builds before any routing
    final bool versionAllowed = await VersionCheckService.isVersionAllowed();
    if (!mounted) return;
    if (!versionAllowed) {
      // Ensure minimum splash animation has played before showing block screen
      await Future.wait([_animController.forward()]);
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/update-required');
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final String? appMode = prefs.getString(AppConstants.prefsAppModeKey);
    final String? fleetUserName = prefs.getString(AppConstants.prefsFleetUserNameKey);
    final String? userName = prefs.getString(AppConstants.prefsUserNameKey);

    String targetRoute;

    if (appMode == null) {
      if (fleetUserName != null) {
        await prefs.setString(AppConstants.prefsAppModeKey, AppConstants.modeFleet);
        targetRoute = '/home';
      } else {
        // Brand-new install: default to simple mode, camera immediately.
        await prefs.setString(AppConstants.prefsAppModeKey, AppConstants.modeSimple);
        targetRoute = '/simple-camera';
      }
    } else if (appMode == AppConstants.modeSimple) {
      targetRoute = userName != null ? '/simple-camera' : '/simple-setup';
    } else {
      targetRoute = fleetUserName != null ? '/home' : '/login';
    }

    // Ensure the animation has at least a minimum time to play
    final animMinimum = Future.delayed(const Duration(milliseconds: 1000));
    await Future.wait([animMinimum, _animController.forward()]);

    if (!mounted) return;

    Navigator.pushReplacementNamed(context, targetRoute);
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          // Background gradient
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    const Color(0xFFF0F6FF),
                    Colors.white,
                    const Color(0xFFEDF4FF),
                  ],
                ),
              ),
            ),
          ),

          // Subtle blue orb glow top-right
          Positioned(
            top: -60,
            right: -60,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF006BFF).withAlpha(25),
                    const Color(0xFF006BFF).withAlpha(0),
                  ],
                ),
              ),
            ),
          ),

          // Subtle blue orb glow bottom-left
          Positioned(
            bottom: -40,
            left: -40,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFF004BD6).withAlpha(20),
                    const Color(0xFF004BD6).withAlpha(0),
                  ],
                ),
              ),
            ),
          ),

          // Centre content
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Logo
                Image.asset(
                  'assets/images/logo.png',
                  width: 100,
                  height: 100,
                ),

                const SizedBox(height: 24),

                // App name
                AnimatedBuilder(
                  animation: _textOpacity,
                  builder: (context, child) => Opacity(
                    opacity: _textOpacity.value,
                    child: child,
                  ),
                  child: Column(
                    children: [
                      Text(
                        'GPS Camera',
                        style: GoogleFonts.outfit(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF004BD6),
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '- GeoProof',
                        style: GoogleFonts.inter(
                          fontSize: 18,
                          color: const Color(0xFF5C6B73),
                          fontWeight: FontWeight.w600,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 48),

                // Animated dots loader
                AnimatedBuilder(
                  animation: _dotOpacity,
                  builder: (context, child) => Opacity(
                    opacity: _dotOpacity.value,
                    child: child,
                  ),
                  child: const _BouncingDots(),
                ),
              ],
            ),
          ),

          // Version at bottom
          Positioned(
            bottom: 32,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _textOpacity,
              builder: (context, child) => Opacity(
                opacity: _textOpacity.value,
                child: child,
              ),
              child: FutureBuilder<PackageInfo>(
                future: PackageInfo.fromPlatform(),
                builder: (context, snapshot) {
                  final version = snapshot.hasData ? snapshot.data!.version : '';
                  return Text(
                    'Version $version',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: const Color(0xFF5C6B73).withAlpha(130),
                      fontWeight: FontWeight.w500,
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _BouncingDots extends StatefulWidget {
  const _BouncingDots();

  @override
  State<_BouncingDots> createState() => _BouncingDotsState();
}

class _BouncingDotsState extends State<_BouncingDots>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(3, (index) {
        final delay = index * 0.25;
        return AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = (_controller.value - delay).clamp(0.0, 1.0);
            final bounce = Curves.easeInOut.transform(
              (t < 0.5 ? t * 2 : (1 - t) * 2),
            );
            return Transform.translate(
              offset: Offset(0, -8 * bounce),
              child: child,
            );
          },
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 5),
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: index == 1
                  ? const Color(0xFF006BFF)
                  : const Color(0xFF004BD6).withAlpha(index == 0 ? 180 : 140),
              shape: BoxShape.circle,
            ),
          ),
        );
      }),
    );
  }
}
