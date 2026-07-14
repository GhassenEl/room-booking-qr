class Room {
  const Room({
    required this.id,
    required this.name,
    required this.building,
    required this.floor,
    required this.capacity,
    required this.amenities,
    required this.hasProjector,
    required this.hasVisio,
    this.noiseScore = 0.4,
  });

  final String id;
  final String name;
  final String building;
  final int floor;
  final int capacity;
  final List<String> amenities;
  final bool hasProjector;
  final bool hasVisio;
  final double noiseScore;
}

enum BookingStatus { confirmed, checkedIn, cancelled, completed }

class Booking {
  Booking({
    required this.id,
    required this.roomId,
    required this.title,
    required this.organizer,
    required this.attendees,
    required this.start,
    required this.end,
    required this.qrPayload,
    this.status = BookingStatus.confirmed,
    this.aiScore,
    this.aiReason,
  });

  final String id;
  final String roomId;
  String title;
  String organizer;
  int attendees;
  DateTime start;
  DateTime end;
  final String qrPayload;
  BookingStatus status;
  final double? aiScore;
  final String? aiReason;

  bool overlaps(DateTime a, DateTime b) => start.isBefore(b) && end.isAfter(a);
}

class AiParseResult {
  const AiParseResult({
    required this.attendees,
    required this.start,
    required this.end,
    required this.needProjector,
    required this.needVisio,
    required this.title,
    required this.rawConfidence,
    this.notes = '',
  });

  final int attendees;
  final DateTime start;
  final DateTime end;
  final bool needProjector;
  final bool needVisio;
  final String title;
  final double rawConfidence;
  final String notes;
}

class RoomSuggestion {
  const RoomSuggestion({
    required this.room,
    required this.score,
    required this.reasons,
  });

  final Room room;
  final double score;
  final List<String> reasons;
}
