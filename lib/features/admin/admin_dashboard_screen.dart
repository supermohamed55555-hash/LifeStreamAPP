import 'package:flutter/material.dart';

class AdminDashboardScreen extends StatelessWidget {
  const AdminDashboardScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('لوحة التحكم والإدارة'),
      ),
      body: const Center(
        child: Text('شاشة لوحة التحكم (مرحلة 7)'),
      ),
    );
  }
}
