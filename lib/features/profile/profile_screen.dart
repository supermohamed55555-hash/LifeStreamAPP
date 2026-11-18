import 'package:flutter/material.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('حسابي والملف الطبي'),
      ),
      body: const Center(
        child: Text('شاشة الحساب (مرحلة 6)'),
      ),
    );
  }
}
