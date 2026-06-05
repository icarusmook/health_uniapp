import 'package:flutter/material.dart';
import '../services/health_service.dart';

class TimelineScreen extends StatefulWidget {
  final HealthService service;
  const TimelineScreen({super.key, required this.service});

  @override
  State<TimelineScreen> createState() => _TimelineScreenState();
}

class _TimelineScreenState extends State<TimelineScreen> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('하루 타임라인'),
        backgroundColor: const Color(0xFF378ADD),
        foregroundColor: Colors.white,
      ),
      body: const Center(child: Text('타임라인 화면 (준비 중)')),
    );
  }
}
