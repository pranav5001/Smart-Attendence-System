import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';

void main() {
  runApp(const FaceSyncApp());
}

// ---- App-wide color palette: White + Blue-gray ----
class AppColors {
  static const Color background = Color(0xFFFFFFFF);
  static const Color blueGrayDark = Color(0xFF37474F);   // primary dark
  static const Color blueGrayMid = Color(0xFF607D8B);    // primary
  static const Color blueGrayLight = Color(0xFFCFD8DC);  // surfaces
  static const Color accent = Color(0xFF90A4AE);
  static const Color offBlack = Color(0xFF102027);
  static const Color cardBg = Color(0xFFF5F7F8);
  static const Color successGreen = Color(0xFF2E7D32);
  static const Color warningOrange = Color(0xFFE65100);
}

class FaceSyncApp extends StatelessWidget {
  const FaceSyncApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Face Sync',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: AppColors.background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.blueGrayMid,
          primary: AppColors.blueGrayMid,
          surface: AppColors.background,
        ),
        fontFamily: 'Roboto',
        useMaterial3: true,
        appBarTheme: const AppBarTheme(
          backgroundColor: AppColors.background,
          elevation: 0,
          scrolledUnderElevation: 0,
          iconTheme: IconThemeData(color: AppColors.blueGrayDark),
          titleTextStyle: TextStyle(
            color: AppColors.blueGrayDark,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      home: const TubeLightSplashScreen(),
    );
  }
}
