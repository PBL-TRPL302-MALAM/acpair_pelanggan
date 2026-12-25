import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'screens/auth/forgot_pin_screen.dart';
import 'screens/auth/registration_otp_screen.dart';
import 'screens/login_screen.dart';
import 'services/auth_session_manager.dart';
import 'services/registration_draft_service.dart';
import 'screens/main_navigation_shell.dart';
import 'screens/splash_screen.dart';
import 'theme/app_colors.dart';

export 'screens/splash_screen.dart';

typedef AuthSessionGate = SplashScreen;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );
  runApp(const ACPairApp());
}

class ACPairApp extends StatelessWidget {
  const ACPairApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AcPair',
      debugShowCheckedModeBanner: false,
      navigatorKey: AuthSessionManager.navigatorKey,
      scaffoldMessengerKey: AuthSessionManager.scaffoldMessengerKey,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: GoogleFonts.plusJakartaSans().fontFamily,
        scaffoldBackgroundColor: AppColors.pageBackground,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.primary,
          primary: AppColors.primary,
          surface: Colors.white,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: AppColors.textPrimary),
        ),
      ),
      routes: {
        '/login': (_) => const LoginScreen(),
        '/home': (_) => const MainNavigationShell(),
        RegistrationOtpScreen.routeName: (ctx) {
          final args = ModalRoute.of(ctx)?.settings.arguments;
          return RegistrationOtpScreen(
            draft: args is RegistrationDraft ? args : null,
          );
        },
        ForgotPinScreen.routeName: (_) => const ForgotPinScreen(),
      },
      home: const SplashScreen(),
    );
  }
}
