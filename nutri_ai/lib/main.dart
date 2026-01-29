import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nutri_ai/screens/doctor_dashboard.dart';
import 'package:nutri_ai/screens/patient_dashboard.dart';
import 'screens/splash_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/register_screen.dart';
import 'screens/login_screen.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  // Explicitly set Firestore host to your region (asia-south1)
  FirebaseFirestore.instance.settings = const Settings(
    host: 'firestore.googleapis.com',
    sslEnabled: true,
    persistenceEnabled: true,
  );
  runApp(const NutriAIApp());
}

class NutriAIApp extends StatelessWidget {
  const NutriAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF6C63FF),
    );
    return MaterialApp(
      debugShowCheckedModeBanner: false, // 👈 Add this

      title: 'Nutri-AI',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        textTheme: GoogleFonts.interTextTheme(Theme.of(context).textTheme),
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const SplashScreen(),
        '/role-selection': (_) => const RoleSelectionScreen(), // ✅ renamed
        '/register': (_) => const RegisterScreen(),
        '/login': (_) => const LoginScreen(),
        '/patient': (_) => const PatientDashboard(),
        '/doctor': (_) => const DoctorDashboard(),
      },
    );
  }
}
