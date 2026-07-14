import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../app_state.dart';
import '../models.dart';
import 'booking_qr_screen.dart';

class AiBookScreen extends StatefulWidget {
  const AiBookScreen({super.key});

  @override
  State<AiBookScreen> createState() => _AiBookScreenState();
}

class _AiBookScreenState extends State<AiBookScreen> {
  final controller = TextEditingController(
    text: 'Réserve demain à 14h pendant 1h pour 10 personnes avec projecteur et visio',
  );
  final organizerCtrl = TextEditingController(text: 'Ghassen');
  AiParseResult? parsed;
  List<RoomSuggestion> suggestions = [];
  bool loading = false;

  @override
  void dispose() {
    controller.dispose();
    organizerCtrl.dispose();
    super.dispose();
  }

  Future<void> runAi() async {
    final state = AppStateScope.of(context);
    setState(() => loading = true);
    await Future<void>.delayed(const Duration(milliseconds: 450));
    final intent = state.ai.parseIntent(controller.text);
    final ranked = state.suggest(intent);
    setState(() {
      parsed = intent;
      suggestions = ranked;
      loading = false;
    });
  }

  Future<void> book(RoomSuggestion s) async {
    final state = AppStateScope.of(context);
    final intent = parsed!;
    if (state.hasConflict(s.room.id, intent.start, intent.end)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Créneau déjà pris sur cette salle')),
      );
      return;
    }
    final booking = state.createBooking(
      roomId: s.room.id,
      title: intent.title,
      organizer: organizerCtrl.text.trim().isEmpty ? 'Invité' : organizerCtrl.text.trim(),
      attendees: intent.attendees,
      start: intent.start,
      end: intent.end,
      aiScore: s.score,
      aiReason: s.reasons.take(2).join(' · '),
    );
    if (!mounted) return;
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => BookingQrScreen(bookingId: booking.id)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat("EEE d MMM · HH:mm", 'fr_FR');
    return CustomScrollView(
      slivers: [
        SliverAppBar.large(
          title: const Text('Réservation IA'),
          flexibleSpace: FlexibleSpaceBar(
            background: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFF0B3D3A), Color(0xFF0F766E)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Décris ton besoin en langage naturel — l’IA locale parse l’intent et classe les salles.',
                style: TextStyle(height: 1.4),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: controller,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: 'Demande (FR)',
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: organizerCtrl,
                decoration: InputDecoration(
                  labelText: 'Organisateur',
                  filled: true,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: loading ? null : runAi,
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                      )
                    : const Icon(Icons.psychology_alt),
                label: Text(loading ? 'Analyse…' : 'Analyser & recommander'),
              ),
              if (parsed != null) ...[
                const SizedBox(height: 18),
                _IntentCard(parsed: parsed!, df: df),
                const SizedBox(height: 14),
                Text('Suggestions IA', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 8),
                ...suggestions.map(
                  (s) => _SuggestionTile(
                    suggestion: s,
                    onBook: s.score < 40 ? null : () => book(s),
                  ),
                ),
              ],
            ],
          ),
        ),
        ),
      ],
    );
  }
}

class _IntentCard extends StatelessWidget {
  const _IntentCard({required this.parsed, required this.df});
  final AiParseResult parsed;
  final DateFormat df;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: const Color(0xFFE6F4F2),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.insights, color: Color(0xFF0F766E)),
                const SizedBox(width: 8),
                Text('Intent détecté', style: Theme.of(context).textTheme.titleSmall),
                const Spacer(),
                Chip(
                  label: Text('${(parsed.rawConfidence * 100).round()}%'),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('${parsed.title} · ${parsed.attendees} pers.'),
            Text('${df.format(parsed.start)} → ${DateFormat.Hm().format(parsed.end)}'),
            Text(
              [
                if (parsed.needProjector) 'projecteur',
                if (parsed.needVisio) 'visio',
              ].isEmpty
                  ? 'Équipement: libre'
                  : 'Équipement: ${[
                      if (parsed.needProjector) 'projecteur',
                      if (parsed.needVisio) 'visio',
                    ].join(', ')}',
            ),
          ],
        ),
      ),
    );
  }
}

class _SuggestionTile extends StatelessWidget {
  const _SuggestionTile({required this.suggestion, this.onBook});
  final RoomSuggestion suggestion;
  final VoidCallback? onBook;

  @override
  Widget build(BuildContext context) {
    final r = suggestion.room;
    final color = suggestion.score >= 75
        ? const Color(0xFF047857)
        : suggestion.score >= 50
            ? const Color(0xFFB45309)
            : const Color(0xFFB91C1C);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('${r.name} · ${r.building}', style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
                Text('${suggestion.score.round()}', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 18)),
              ],
            ),
            Text('${r.capacity} places · étage ${r.floor}'),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: suggestion.reasons
                  .take(3)
                  .map((x) => Chip(label: Text(x), visualDensity: VisualDensity.compact, materialTapTargetSize: MaterialTapTargetSize.shrinkWrap))
                  .toList(),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton.tonal(
                onPressed: onBook,
                child: const Text('Réserver + QR'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
