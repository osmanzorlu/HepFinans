import 'package:flutter/material.dart';
import 'screens/home_screen.dart'; // Yeni ekranı import ettik

void main() async {
  // 1. BU SATIR ÇOK ÖNEMLİ: Ekrana çizim yapılmadan önce
  // Flutter motorunun (ve SQLite'ın) hazır olduğundan emin olur.
  WidgetsFlutterBinding.ensureInitialized();

  runApp(const HepFinansApp());
}

class HepFinansApp extends StatelessWidget {
  const HepFinansApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'HepFinans',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(useMaterial3: true, colorSchemeSeed: Colors.green),
      home: const HomeScreen(), // Ana ekran olarak HomeScreen'i belirledik
    );
  }
}
