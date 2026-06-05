import 'package:flutter/material.dart';
import '../services/health_service.dart';

class WorkoutScreen extends StatefulWidget {
  final HealthService service;
  const WorkoutScreen({super.key, required this.service});

  @override
  State<WorkoutScreen> createState() => _WorkoutScreenState();
}

class _WorkoutScreenState extends State<WorkoutScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('운동 기록'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(child: Text('운동 기록 화면 (준비 중)')),
    );
  }
}
