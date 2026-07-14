import 'package:flutter_test/flutter_test.dart';
import 'package:room_booking_qr/ai_engine.dart';

void main() {
  test('NLP parses French booking intent', () {
    final engine = RoomAiEngine();
    final now = DateTime(2026, 7, 14, 9, 0);
    final intent = engine.parseIntent(
      'Réserve demain à 14h pendant 1h pour 10 personnes avec projecteur et visio',
      now: now,
    );
    expect(intent.attendees, 10);
    expect(intent.needProjector, isTrue);
    expect(intent.needVisio, isTrue);
    expect(intent.start.hour, 14);
    expect(intent.end.difference(intent.start).inMinutes, 60);
  });
}
