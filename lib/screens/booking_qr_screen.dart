import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:intl/intl.dart';
import '../app_state.dart';
import '../models.dart';

class BookingQrScreen extends StatelessWidget {
  const BookingQrScreen({super.key, required this.bookingId});

  final String bookingId;

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    final b = state.bookings.firstWhere((x) => x.id == bookingId);
    final room = state.roomById(b.roomId);
    final df = DateFormat("EEE d MMM · HH:mm", 'fr_FR');

    return Scaffold(
      appBar: AppBar(title: const Text('QR d’accès')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(b.title, style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${room.name} · ${room.building}'),
          Text('${df.format(b.start)} → ${DateFormat.Hm().format(b.end)}'),
          Text('${b.organizer} · ${b.attendees} personnes'),
          if (b.aiScore != null) ...[
            const SizedBox(height: 8),
            Text('Score IA ${b.aiScore!.round()}% — ${b.aiReason ?? ''}',
                style: const TextStyle(color: Color(0xFF0F766E))),
          ],
          const SizedBox(height: 24),
          Center(
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: const Color(0xFFCCFBF1), width: 2),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: QrImageView(
                data: b.qrPayload,
                version: QrVersions.auto,
                size: 220,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Color(0xFF0B3D3A),
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Color(0xFF0F766E),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          SelectableText(
            b.qrPayload,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 12, color: Colors.black54),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: b.status == BookingStatus.cancelled
                ? null
                : () {
                    final err = state.checkInWithQr(b.qrPayload);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(err ?? 'Check-in réussi pour ${room.name}')),
                    );
                  },
            icon: const Icon(Icons.verified),
            label: const Text('Simuler scan / check-in'),
          ),
        ],
      ),
    );
  }
}
