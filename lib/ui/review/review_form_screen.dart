import 'package:flutter/material.dart';

class ReviewFormScreen extends StatelessWidget {
  const ReviewFormScreen({super.key, required this.mealId});

  final String mealId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Review')),
      body: const Center(child: Text('Review')),
    );
  }
}
