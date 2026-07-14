import 'models.dart';

/// Moteur IA local : NLP (FR) + scoring multi-critères pour recommander une salle.
class RoomAiEngine {
  static final _hours = RegExp(
    r'(?:à|a)\s*(\d{1,2})\s*h(?:\s*(\d{2}))?|(\d{1,2}):(\d{2})',
    caseSensitive: false,
  );
  static final _duration = RegExp(
    r'(?:pendant|dur(?:é|e)e?)\s*(\d+)\s*h(?:eures?)?|(\d+)\s*(?:heure|heures)\b|(\d+)\s*(?:min|minutes?)\b',
    caseSensitive: false,
  );
  static final _people = RegExp(
    r'(\d+)\s*(?:pers(?:onnes?)?|collègues?|participants?|places?)',
    caseSensitive: false,
  );

  AiParseResult parseIntent(String text, {DateTime? now}) {
    final n = now ?? DateTime.now();
    final lower = text.toLowerCase().trim();
    var confidence = 0.45;

    var attendees = 6;
    final pe = _people.firstMatch(lower);
    if (pe != null) {
      attendees = int.parse(pe.group(1)!);
      confidence += 0.15;
    }

    var start = DateTime(n.year, n.month, n.day, n.hour + 1, 0);
    if (lower.contains('demain')) {
      start = DateTime(n.year, n.month, n.day + 1, 10, 0);
      confidence += 0.12;
    } else if (lower.contains("aujourd'hui") || lower.contains('aujourdhui')) {
      start = DateTime(n.year, n.month, n.day, n.hour + 1, 0);
      confidence += 0.08;
    } else if (lower.contains('lundi')) {
      start = _nextWeekday(n, DateTime.monday).copyWith(hour: 10, minute: 0);
      confidence += 0.1;
    } else if (lower.contains('mardi')) {
      start = _nextWeekday(n, DateTime.tuesday).copyWith(hour: 10, minute: 0);
      confidence += 0.1;
    }

    final hm = _hours.firstMatch(lower);
    if (hm != null) {
      final h = int.parse(hm.group(1) ?? hm.group(3)!);
      final m = int.parse(hm.group(2) ?? hm.group(4) ?? '0');
      start = DateTime(start.year, start.month, start.day, h.clamp(0, 23), m.clamp(0, 59));
      confidence += 0.15;
    }

    var minutes = 60;
    final dm = _duration.firstMatch(lower);
    if (dm != null) {
      if (dm.group(1) != null) {
        minutes = int.parse(dm.group(1)!) * 60;
      } else if (dm.group(2) != null) {
        minutes = int.parse(dm.group(2)!) * 60;
      } else {
        minutes = int.parse(dm.group(3)!);
      }
      confidence += 0.1;
    } else if (lower.contains('demi-journée') || lower.contains('matin entier')) {
      minutes = 180;
      confidence += 0.08;
    } else if (RegExp(r'\b1\s*h\b').hasMatch(lower) && !RegExp(r'(?:à|a)\s*1\s*h').hasMatch(lower)) {
      minutes = 60;
      confidence += 0.05;
    }

    final needProjector =
        lower.contains('projecteur') || lower.contains('présentation') || lower.contains('presentation');
    final needVisio =
        lower.contains('visio') || lower.contains('teams') || lower.contains('zoom') || lower.contains('hybride');
    if (needProjector || needVisio) confidence += 0.08;

    var title = 'Réunion';
    if (lower.contains('standup') || lower.contains('daily')) {
      title = 'Daily standup';
    } else if (lower.contains('interview') || lower.contains('entretien')) {
      title = 'Entretien';
    } else if (lower.contains('workshop') || lower.contains('atelier')) {
      title = 'Atelier';
    } else if (lower.contains('brainstorm')) {
      title = 'Brainstorm';
    }

    return AiParseResult(
      attendees: attendees.clamp(1, 80),
      start: start,
      end: start.add(Duration(minutes: minutes)),
      needProjector: needProjector,
      needVisio: needVisio,
      title: title,
      rawConfidence: confidence.clamp(0.0, 0.99),
      notes: 'Intent détecté en local (regex + heuristiques FR)',
    );
  }

  List<RoomSuggestion> recommend({
    required List<Room> rooms,
    required List<Booking> bookings,
    required AiParseResult intent,
  }) {
    final suggestions = <RoomSuggestion>[];
    for (final room in rooms) {
      final reasons = <String>[];
      var score = 55.0;

      if (room.capacity < intent.attendees) {
        score -= 40;
        reasons.add('Trop petite (${room.capacity} < ${intent.attendees})');
      } else {
        final fill = intent.attendees / room.capacity;
        if (fill >= 0.45 && fill <= 0.85) {
          score += 22;
          reasons.add('Taux de remplissage optimal (${(fill * 100).round()}%)');
        } else if (fill < 0.35) {
          score -= 8;
          reasons.add('Un peu grande pour ${intent.attendees} pers.');
        } else {
          score += 10;
          reasons.add('Capacité adaptée');
        }
      }

      final conflict = bookings.any(
        (b) =>
            b.roomId == room.id &&
            b.status != BookingStatus.cancelled &&
            b.overlaps(intent.start, intent.end),
      );
      if (conflict) {
        score -= 50;
        reasons.add('Créneau déjà réservé');
      } else {
        score += 15;
        reasons.add('Créneau libre');
      }

      if (intent.needProjector) {
        if (room.hasProjector) {
          score += 12;
          reasons.add('Projecteur disponible');
        } else {
          score -= 18;
          reasons.add('Pas de projecteur');
        }
      }
      if (intent.needVisio) {
        if (room.hasVisio) {
          score += 12;
          reasons.add('Visio équipée');
        } else {
          score -= 16;
          reasons.add('Pas de visioconférence');
        }
      }

      // Pénalité bruit pour workshops / brainstorm
      if (intent.title.toLowerCase().contains('brainstorm') || intent.title.toLowerCase().contains('atelier')) {
        score += (1 - room.noiseScore) * 10;
        if (room.noiseScore < 0.35) reasons.add('Zone calme pour atelier');
      }

      // Préférence étages bas pour gros groupes
      if (intent.attendees >= 12 && room.floor <= 1) {
        score += 6;
        reasons.add('Accès facile (RDC / 1er)');
      }

      suggestions.add(
        RoomSuggestion(
          room: room,
          score: score.clamp(0, 100),
          reasons: reasons,
        ),
      );
    }
    suggestions.sort((a, b) => b.score.compareTo(a.score));
    return suggestions;
  }

  DateTime _nextWeekday(DateTime from, int weekday) {
    var d = DateTime(from.year, from.month, from.day);
    while (d.weekday != weekday) {
      d = d.add(const Duration(days: 1));
    }
    if (!d.isAfter(from)) d = d.add(const Duration(days: 7));
    return d;
  }
}
