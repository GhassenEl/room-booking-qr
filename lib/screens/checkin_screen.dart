import 'package:flutter/material.dart';
import '../app_state.dart';
import '../models.dart';
import 'booking_qr_screen.dart';

class CheckInScreen extends StatefulWidget {
  const CheckInScreen({super.key});

  @override
  State<CheckInScreen> createState() => _CheckInScreenState();
}

class _CheckInScreenState extends State<CheckInScreen> {
  final codeCtrl = TextEditingController();
  String? message;
  bool ok = false;

  @override
  void dispose() {
    codeCtrl.dispose();
    super.dispose();
  }

  void submit() {
    final state = AppStateScope.of(context);
    final err = state.checkInWithQr(codeCtrl.text.trim());
    setState(() {
      ok = err == null;
      message = err ?? 'Check-in validé';
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final confirmed = state.bookings
        .where((b) => b.status == BookingStatus.confirmed)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Check-in QR')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Scanne le QR (ou colle le payload) pour valider l’entrée en salle.',
            style: TextStyle(height: 1.4),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: codeCtrl,
            decoration: InputDecoration(
              labelText: 'Payload QR (BOOK|…)',
              filled: true,
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
            ),
            minLines: 2,
            maxLines: 3,
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            onPressed: submit,
            icon: const Icon(Icons.qr_code_scanner),
            label: const Text('Valider check-in'),
          ),
          if (message != null) ...[
            const SizedBox(height: 12),
            Card(
              color: ok ? const Color(0xFFD1FAE5) : const Color(0xFFFEE2E2),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(message!, style: TextStyle(color: ok ? const Color(0xFF065F46) : const Color(0xFF991B1B))),
              ),
            ),
          ],
          const SizedBox(height: 22),
          Text('Réservations à scanner', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          ...confirmed.map((b) {
            final room = state.roomById(b.roomId);
            return ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('${b.title} · ${room.name}'),
              subtitle: Text(b.qrPayload, maxLines: 1, overflow: TextOverflow.ellipsis),
              trailing: IconButton(
                icon: const Icon(Icons.qr_code_2),
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: b.id)),
                ),
              ),
              onTap: () {
                codeCtrl.text = b.qrPayload;
                setState(() {});
              },
            );
          }),
        ],
      ),
    );
  }
}
