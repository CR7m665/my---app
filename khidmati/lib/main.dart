import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/theme/app_theme.dart';
import 'screens/splash/splash_video_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://ghzvzlijmvojjwasslpp.supabase.co',
    publishableKey: 'sb_publishable_QMmhEYt2GIRnCouiGUTIfA_QluueZkF',
  );

  runApp(const KhidmatiApp());
}

class KhidmatiApp extends StatelessWidget {
  const KhidmatiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'خدماتي',
      theme: AppTheme.lightTheme(),
      darkTheme: AppTheme.darkTheme(),
      themeMode: ThemeMode.system,
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const SplashVideoScreen(),
    );
  }
}
