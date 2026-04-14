import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_core/firebase_core.dart';
import 'providers/auth_provider.dart';
import 'screens/login_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/user_dashboard.dart';
import 'screens/admin_dashboard.dart';
import 'firebase_options.dart';
import 'providers/requirements_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => RequirementsProvider()),
      ],
      child: MaterialApp(
        title: 'DocuHub',
        theme: ThemeData(
          primarySwatch: Colors.blue,
        ),
        home: AppWrapper(), // CHANGED: Use AppWrapper instead of direct Consumer
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}

class AppWrapper extends StatefulWidget {
  @override
  _AppWrapperState createState() => _AppWrapperState();
}

class _AppWrapperState extends State<AppWrapper> {
  bool _showSplash = true;

  void _handleSplashComplete() {
    setState(() {
      _showSplash = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    // Show splash screen first
    if (_showSplash) {
      return SplashScreen(onAnimationComplete: _handleSplashComplete);
    }

    // After splash, show the main auth logic
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        if (auth.currentUser != null) {
          if (auth.currentUser?.role == 'admin') {
            return AdminDashboard();
          } else {
            return UserDashboard();
          }
        } else {
          return LoginScreen();
        }
      },
    );
  }
}