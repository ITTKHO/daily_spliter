import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'theme/app_theme.dart';
import 'providers/expense_provider.dart';
import 'screens/splash_screen.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DSpliterApp());
}

class DSpliterApp extends StatelessWidget {
  const DSpliterApp({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = buildAppTheme();
    return ChangeNotifierProvider(
      create: (_) => ExpenseProvider()..loadExpenses(),
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'D-SPLITER',
        theme: theme,
        routes: {
          '/': (_) => const SplashScreen(next: HomeScreen()),
          '/home': (_) => const HomeScreen(),
        },
      ),
    );
  }
}
