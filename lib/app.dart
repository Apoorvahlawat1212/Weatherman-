import 'package:flutter/material.dart';

import 'ui/screens/add_location_screen.dart';
import 'ui/screens/alert_settings_screen.dart';
import 'ui/screens/debug_screen.dart';
import 'ui/screens/home_screen.dart';
import 'ui/theme.dart';

class WeathermanApp extends StatelessWidget {
  const WeathermanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Weatherman',
      theme: WeathermanTheme.light,
      darkTheme: WeathermanTheme.dark,
      themeMode: ThemeMode.system,
      debugShowCheckedModeBanner: false,
      initialRoute: '/',
      onGenerateRoute: _router,
    );
  }

  Route<dynamic>? _router(RouteSettings settings) {
    switch (settings.name) {
      case '/':
        return MaterialPageRoute(builder: (_) => const HomeScreen());
      case '/add-location':
        return MaterialPageRoute(builder: (_) => const AddLocationScreen());
      case '/settings':
        return MaterialPageRoute(builder: (_) => const AlertSettingsScreen());
      case '/debug':
        final locationId = settings.arguments as int;
        return MaterialPageRoute(
            builder: (_) => DebugScreen(locationId: locationId));
      default:
        return null;
    }
  }
}
