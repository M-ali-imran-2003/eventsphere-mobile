import 'package:flutter/material.dart';

/// Shows a single ticket's QR code + checked-in status.
/// TODO: render QR via qr_flutter using the ticket's qrCodeHash.
class TicketDetailScreen extends StatelessWidget {
  const TicketDetailScreen({required this.ticketId, super.key});

  final String ticketId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ticket')),
      body: Center(child: Text('TODO: ticket $ticketId detail + QR')),
    );
  }
}
