import 'package:flutter/material.dart';

/// Organizer-only: camera QR scan + geolocation -> check-in.
/// TODO: build out using mobile_scanner + geolocator, calling
/// ApiEndpoints.scanTicket(eventId).
class ScanTicketScreen extends StatelessWidget {
  const ScanTicketScreen({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Ticket')),
      body: Center(child: Text('TODO: QR scanner for event $eventId')),
    );
  }
}
