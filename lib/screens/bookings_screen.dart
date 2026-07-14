import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_state.dart';
import '../models.dart';
import 'booking_qr_screen.dart';

class BookingsScreen extends StatelessWidget {
  const BookingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final df = DateFormat("EEE d MMM HH:mm", 'fr_FR');
    final items = state.bookings;
    return Scaffold(
      appBar: AppBar(title: const Text('Réservations')),
      body: items.isEmpty
          ? const Center(child: Text('Aucune réservation'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final b = items[i];
                final room = state.roomById(b.roomId);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  child: ListTile(
                    title: Text('${b.title} · ${room.name}'),
                    subtitle: Text(
                      '${df.format(b.start)} → ${DateFormat.Hm().format(b.end)}\n'
                      '${b.organizer} · ${b.attendees} pers. · ${_statusLabel(b.status)}'
                      '${b.aiScore != null ? ' · IA ${b.aiScore!.round()}%' : ''}',
                    ),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (v) {
                        if (v == 'qr') {
                          Navigator.of(context).push(
                            MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: b.id)),
                          );
                        } else if (v == 'cancel') {
                          state.cancel(b.id);
                        }
                      },
                      itemBuilder: (_) => [
                        const PopupMenuItem(value: 'qr', child: Text('Voir QR')),
                        if (b.status != BookingStatus.cancelled)
                          const PopupMenuItem(value: 'cancel', child: Text('Annuler')),
                      ],
                    ),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: b.id)),
                    ),
                  ),
                );
              },
            ),
    );
  }

  String _statusLabel(BookingStatus s) => switch (s) {
        BookingStatus.confirmed => 'confirmée',
        BookingStatus.checkedIn => 'check-in',
        BookingStatus.cancelled => 'annulée',
        BookingStatus.completed => 'terminée',
      };
}
