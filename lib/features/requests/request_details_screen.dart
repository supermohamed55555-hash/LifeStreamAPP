import 'package:flutter/material.dart';

class RequestDetailsScreen extends StatelessWidget {
  final String requestId;

  const RequestDetailsScreen({super.key, required this.requestId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تفاصيل طلب التبرع'),
      ),
      body: Center(
        child: Text('شاشة تفاصيل الطلب ($requestId) (مرحلة 5)'),
      ),
    );
  }
}
