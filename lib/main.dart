import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
import 'theme/app_theme.dart';
import 'screens/home/home_screen.dart';
import 'screens/game/game_setup_screen.dart';
import 'screens/game/game_board_screen.dart';
import 'screens/game/question_screen.dart';
import 'screens/game/final_round_screen.dart';
import 'screens/game/winner_screen.dart';
import 'screens/placeholder_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const FahlawApp());
}

class FahlawApp extends StatelessWidget {
  const FahlawApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'فهلوة',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.theme,
      locale: const Locale('ar'),
      builder: (context, child) => Directionality(
        textDirection: TextDirection.rtl,
        child: child!,
      ),
      initialRoute: '/',
      routes: {
        '/': (_) => const HomeScreen(),
        '/game-setup': (_) => const GameSetupScreen(),
        '/game-board': (_) => const GameBoardScreen(),
        '/question':    (_) => const QuestionScreen(),
        '/final-round': (_) => const FinalRoundScreen(),
        '/winner':      (_) => const WinnerScreen(),
        '/categories': (_) => const PlaceholderScreen(title: 'الفئات'),
        '/tournaments': (_) => const PlaceholderScreen(title: 'البطولات'),
        '/store': (_) => const PlaceholderScreen(title: 'المتجر'),
        '/settings': (_) => const PlaceholderScreen(title: 'الإعدادات'),
        '/friends': (_) => const PlaceholderScreen(title: 'الأصدقاء'),
        '/stats': (_) => const PlaceholderScreen(title: 'الإحصائيات'),
      },
    );
  }
}
