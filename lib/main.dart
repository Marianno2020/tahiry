import 'package:flutter/material.dart';

import 'core/theme.dart';
import 'pages/shell_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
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
