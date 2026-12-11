import 'package:flutter/material.dart';

class MealListScreen extends StatelessWidget {
  const MealListScreen({super.key, required this.type, required this.value});

  final String type;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Meals')),
      body: const Center(child: Text('Meals')),
    );
  }
}
