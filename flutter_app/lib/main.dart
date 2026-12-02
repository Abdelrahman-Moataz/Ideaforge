import 'package:flutter/material.dart';
import 'app_state.dart';
import 'cloud.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Cloud.init();
  final state = AppState();
  await state.load();
  runApp(IdeaForgeApp(state: state));
}

class IdeaForgeApp extends StatelessWidget {
  final AppState state;
  const IdeaForgeApp({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'IdeaForge',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      themeMode: ThemeMode.dark,
      darkTheme: buildTheme(),
      home: ListenableBuilder(
        listenable: state,
        builder: (_, __) => state.needsAuth ? AuthScreen(state: state) : HomeScreen(state: state),
      ),
    );
  }
}
