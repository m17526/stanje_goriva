import 'package:flutter/material.dart';
import 'screens/agregati_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const StanjeGorivaApp());
}

class StanjeGorivaApp extends StatelessWidget {
  const StanjeGorivaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Stanje Goriva',
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const AgregatiScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}
