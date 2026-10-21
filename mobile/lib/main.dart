import 'package:flutter/material.dart';

import 'screens/chat_screen.dart';

void main() => runApp(const PolicyApp());

class PolicyApp extends StatelessWidget {
  const PolicyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NAU Policy Assistant',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: const Color(0xFF1F3A68), useMaterial3: true),
      home: const ChatScreen(),
    );
  }
}
