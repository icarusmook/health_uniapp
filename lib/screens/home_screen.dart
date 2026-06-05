import 'package:flutter/material.dart';
import '../services/health_service.dart';

class HomeScreen extends StatefulWidget {
  final HealthService service;
  const HomeScreen({super.key, required this.service});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('홈'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(child: Text('홈 화면 (준비 중)')),
    );
  }
}
