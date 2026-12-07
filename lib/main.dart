import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/calculator_provider.dart';
import 'utils/ad_manager.dart';
import 'utils/theme.dart';
import 'screens/home_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final provider = CalculatorProvider();
  await provider.loadPreferences();
  runApp(
    ChangeNotifierProvider.value(value: provider, child: const MainApp()),
  );
  // Consent + SDK start in the background; every ad load waits for it.
  AdManager.ensureReady();
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CalculatorProvider>(context);
    
    return MaterialApp(
      title: 'PercentPro',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightMode,
      darkTheme: AppTheme.darkMode,
      themeMode: provider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
      home: const HomePage(),
    );
  }
}
