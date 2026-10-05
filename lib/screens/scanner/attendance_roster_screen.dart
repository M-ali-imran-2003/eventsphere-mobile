import 'package:flutter/material.dart';

/// Organizer-only: live attendance list.
/// TODO: wire to ApiEndpoints.getAllTickets(eventId) (already built
/// on the backend).
class AttendanceRosterScreen extends StatelessWidget {
  const AttendanceRosterScreen({required this.eventId, super.key});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Attendance')),
      body: Center(child: Text('TODO: roster for event $eventId')),
    );
  }
}
