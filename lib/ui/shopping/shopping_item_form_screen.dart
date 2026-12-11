import 'package:flutter/material.dart';

class ShoppingItemFormScreen extends StatelessWidget {
  const ShoppingItemFormScreen({super.key, this.itemId});

  final int? itemId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Shopping item')),
      body: const Center(child: Text('Shopping item')),
    );
  }
}
