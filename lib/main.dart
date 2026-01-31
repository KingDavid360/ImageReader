import 'package:flutter/material.dart';
import 'package:flutter_ml_starter/view/home.dart';

import 'tfLiteHelper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize labels
  await TFLiteHelper.initialize();

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VisionLine',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF00B894),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
        fontFamily: 'SF Pro Display', // or your preferred font
      ),
      home: const ClassificationScreen(),
    );
  }
}
