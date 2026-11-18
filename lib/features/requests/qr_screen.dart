import 'package:flutter/material.dart';

class QrScreen extends StatelessWidget {
  final String requestId;

  const QrScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('رمز الاستجابة QR'),
      ),
      body: Center(
        child: Text('شاشة رمز QR ($requestId) (مرحلة 5)'),
      ),
    );
  }
}
