import 'package:flutter/material.dart';
import 'screens/splash_screen.dart';
import 'services/auth_manager.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize auth manager before app starts
  await AuthManager.initialize();
  
  runApp(const AptiJobsApp());
}

class AptiJobsApp extends StatelessWidget {
  const AptiJobsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AptiJobs',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
        useMaterial3: true,
      ),
      home: const SplashScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
