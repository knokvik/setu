import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'home_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 700), () {
      if (mounted) Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(backgroundColor: AppTheme.navy, body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 92, height: 92, decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(30)), child: const Icon(Icons.health_and_safety_rounded, color: AppTheme.teal, size: 58)),
      const SizedBox(height: 22),
      const Text('Setu', style: TextStyle(color: Colors.white, fontSize: 40, fontWeight: FontWeight.w900)),
      const SizedBox(height: 8),
      const Text('Offline care companion', style: TextStyle(color: Colors.white70, fontSize: 17)),
      const SizedBox(height: 38),
      const SizedBox(width: 26, height: 26, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2)),
    ])));
  }
}
