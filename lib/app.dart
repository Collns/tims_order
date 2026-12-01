import 'package:material_ui/material_ui.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

/// Root widget: sets the app title, the Tim Hortons theme and the home screen.
class TimsOrderApp extends StatelessWidget {
  const TimsOrderApp({super.key});

  static const String appName = 'Tim Hortons Order';

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: appName,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      home: const HomeScreen(),
    );
  }
}
