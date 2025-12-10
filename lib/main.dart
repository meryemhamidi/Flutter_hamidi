import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/fruit_screen.dart';
import 'screens/chat_screen.dart';
import 'services/user_session.dart';

Future<void> testAssets() async {
  try {
    debugPrint("🔍 Testing model...");
    final model = await rootBundle.load("assets/models/fruit_model.tflite");
    debugPrint("✅ Model loaded: ${model.lengthInBytes} bytes");
  } catch (e) {
    debugPrint("❌ MODEL ERROR: $e");
  }

  try {
    debugPrint("🔍 Testing labels...");
    final labels = await rootBundle.loadString("assets/models/labels.txt");
    debugPrint("✅ Labels loaded: ${labels.split('\n').length} labels");
  } catch (e) {
    debugPrint("❌ LABELS ERROR: $e");
  }

  try {
    debugPrint("🔍 Testing image...");
    final image = await rootBundle.load("assets/images/logo.png");
    debugPrint("✅ Image loaded: ${image.lengthInBytes} bytes");
  } catch (e) {
    debugPrint("❌ IMAGE ERROR: $e");
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  await testAssets(); // keep your existing function
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: UserSession.instance,
      builder: (context, child) {
        debugPrint("DEBUG: MyApp Rebuilding with ThemeColor: ${UserSession.instance.themeColor} DarkMode: ${UserSession.instance.isDarkMode}");
        final session = UserSession.instance;
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'smart_app_hamidi',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: session.themeColor,
              brightness: Brightness.light,
            ),
            useMaterial3: true,
            scaffoldBackgroundColor: session.backgroundColor,
            iconTheme: IconThemeData(color: session.iconColor),
            elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                 backgroundColor: session.buttonColor,
                 foregroundColor: Colors.white,
              ),
            ),
            // Force app bar consistency for light mode
            appBarTheme: AppBarTheme(
              backgroundColor: session.themeColor,
              foregroundColor: Colors.white,
            ),
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: session.themeColor,
              brightness: Brightness.dark,
            ),
            // In dark mode, we might want to respect background override or stick to dark surface?
            // User asked for granularity. Let's apply it, but background color in dark mode usually shouldn't be white (default in session is white). 
            // If user explicitly picks a color, they might mean it. But defaults must be handled.
            // If session.backgroundColor is White (default) and we are in Dark Mode, we should probably ignore it or use a dark default?
            // The request implies "Granularity" -> if I set Red background, I want Red.
            // But if I toggle Dark Mode, I expect Dark.
            // Let's apply the overrides. If user sets White bg + Dark Mode -> They get White bg with Dark components. That's granular control.
            useMaterial3: true,
            scaffoldBackgroundColor: session.backgroundColor == Colors.white && session.isDarkMode ? Colors.grey[900] : session.backgroundColor,
             iconTheme: IconThemeData(color: session.iconColor),
             elevatedButtonTheme: ElevatedButtonThemeData(
              style: ElevatedButton.styleFrom(
                 backgroundColor: session.buttonColor,
                 foregroundColor: Colors.white,
              ),
            ),
          ),
          themeMode: session.isDarkMode ? ThemeMode.dark : ThemeMode.light,
          initialRoute: '/login',
          routes: {
            '/login': (context) => const LoginPage(),
            '/register': (context) => const RegisterPage(),
            '/home': (context) => const HomePage(),
            '/fruits': (context) => const FruitScreen(),
            '/chatbot': (context) => const ChatScreen(),
          },
        );
      },
    );
  }
}