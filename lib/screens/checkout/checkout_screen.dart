import 'package:flutter/material.dart';

/// Ticket purchase / payment screen. TODO: build out in Week 5
/// alongside the backend payment gateway work.
class CheckoutScreen extends StatelessWidget {
  const CheckoutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
      body: const Center(child: Text('TODO: checkout flow')),
    );
  }
}
