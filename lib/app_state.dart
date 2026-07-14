import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'ai_engine.dart';
import 'models.dart';

class AppState extends ChangeNotifier {
  final _uuid = const Uuid();
  final ai = RoomAiEngine();

  final List<Room> rooms = const [
    Room(
      id: 'r1',
      name: 'Saphir',
      building: 'Bloc A',
      floor: 1,
      capacity: 8,
      amenities: ['Tableau', 'Wi‑Fi'],
      hasProjector: true,
      hasVisio: false,
      noiseScore: 0.25,
    ),
    Room(
      id: 'r2',
      name: 'Émeraude',
      building: 'Bloc A',
      floor: 2,
      capacity: 14,
      amenities: ['Tableau', 'Visio', 'Wi‑Fi'],
      hasProjector: true,
      hasVisio: true,
      noiseScore: 0.35,
    ),
    Room(
      id: 'r3',
      name: 'Améthyste',
      building: 'Bloc B',
      floor: 0,
      capacity: 24,
      amenities: ['Projecteur', 'Son', 'Wi‑Fi'],
      hasProjector: true,
      hasVisio: true,
      noiseScore: 0.55,
    ),
    Room(
      id: 'r4',
      name: 'Focus Pod',
      building: 'Bloc B',
      floor: 1,
      capacity: 4,
      amenities: ['Wi‑Fi'],
      hasProjector: false,
      hasVisio: true,
      noiseScore: 0.15,
    ),
    Room(
      id: 'r5',
      name: 'Forum',
      building: 'Bloc C',
      floor: 0,
      capacity: 40,
      amenities: ['Scène', 'Projecteur', 'Micro'],
      hasProjector: true,
      hasVisio: false,
      noiseScore: 0.7,
    ),
  ];

  final List<Booking> bookings = [];

  void bootstrap() {
    if (bookings.isNotEmpty) return;
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day, 11, 0);
    bookings.add(
      createBooking(
        roomId: 'r2',
        title: 'Sync produit',
        organizer: 'Sara',
        attendees: 8,
        start: start,
        end: start.add(const Duration(hours: 1)),
        aiScore: 88,
        aiReason: 'Démo seed',
        notify: false,
      ),
    );
  }

  Room roomById(String id) => rooms.firstWhere((r) => r.id == id);

  List<Booking> bookingsForRoom(String roomId) =>
      bookings.where((b) => b.roomId == roomId && b.status != BookingStatus.cancelled).toList()
        ..sort((a, b) => a.start.compareTo(b.start));

  Booking createBooking({
    required String roomId,
    required String title,
    required String organizer,
    required int attendees,
    required DateTime start,
    required DateTime end,
    double? aiScore,
    String? aiReason,
    bool notify = true,
  }) {
    final id = _uuid.v4().substring(0, 8);
    final payload =
        'BOOK|$id|$roomId|${start.toIso8601String()}|${end.toIso8601String()}';
    final b = Booking(
      id: id,
      roomId: roomId,
      title: title,
      organizer: organizer,
      attendees: attendees,
      start: start,
      end: end,
      qrPayload: payload,
      aiScore: aiScore,
      aiReason: aiReason,
    );
    bookings.insert(0, b);
    if (notify) notifyListeners();
    return b;
  }

  bool hasConflict(String roomId, DateTime start, DateTime end, {String? excludeId}) {
    return bookings.any(
      (b) =>
          b.roomId == roomId &&
          b.id != excludeId &&
          b.status != BookingStatus.cancelled &&
          b.overlaps(start, end),
    );
  }

  String? checkInWithQr(String payload) {
    final parts = payload.split('|');
    if (parts.length < 3 || parts[0] != 'BOOK') {
      return 'QR invalide';
    }
    final id = parts[1];
    final i = bookings.indexWhere((b) => b.id == id);
    if (i < 0) return 'Réservation introuvable';
    final b = bookings[i];
    if (b.status == BookingStatus.cancelled) return 'Réservation annulée';
    if (b.status == BookingStatus.checkedIn) return 'Déjà en check-in';
    b.status = BookingStatus.checkedIn;
    notifyListeners();
    return null;
  }

  void cancel(String id) {
    final i = bookings.indexWhere((b) => b.id == id);
    if (i < 0) return;
    bookings[i].status = BookingStatus.cancelled;
    notifyListeners();
  }

  List<RoomSuggestion> suggest(AiParseResult intent) =>
      ai.recommend(rooms: rooms, bookings: bookings, intent: intent);
}

class AppStateScope extends InheritedNotifier<AppState> {
  const AppStateScope({
    super.key,
    required AppState notifier,
    required super.child,
  }) : super(notifier: notifier);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppStateScope>();
    assert(scope != null, 'AppStateScope missing');
    return scope!.notifier!;
  }
}
