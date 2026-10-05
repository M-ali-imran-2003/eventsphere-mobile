import 'package:flutter/material.dart';

/// Attendee's ticket list. TODO: build out once wired to TicketService.
class MyTicketsScreen extends StatelessWidget {
  const MyTicketsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('My Tickets')),
      body: const Center(child: Text('TODO: my tickets list')),
    );
  }
}
