import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'pages/shell_page.dart';
import 'services/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await NotificationService.instance.init();
  } catch (e) {
    // Les notifications ne doivent jamais empêcher l'application de démarrer.
    debugPrint('Notifications indisponibles : $e');
  }
  runApp(const TahiryApp());
}

class TahiryApp extends StatelessWidget {
  const TahiryApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Tahiry',
      debugShowCheckedModeBanner: false,
      theme: tahiryTheme(),
      home: const ShellPage(),
    );
  }
}
