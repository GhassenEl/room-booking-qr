# Réservation de salles + QR Code (Flutter · IA)

Application Flutter pour réserver des salles avec **QR d’accès** et un moteur **IA locale** (NLP FR + scoring multi-critères).

## Fonctionnalités

- Demande en langage naturel (« demain à 14h pour 10 personnes avec projecteur »)
- Parsing d’intent (date, durée, capacité, équipements)
- Recommandation classée des salles (capacité, conflits, projecteur/visio, bruit, accès)
- Génération **QR Code** par réservation
- Check-in via scan / collage du payload QR

## Lancer

```bash
cd mini-projects/mobile/room-booking-qr
flutter pub get
flutter run -d chrome        # web
# ou émulateur / téléphone
flutter run
```

## Structure

- `lib/ai_engine.dart` — NLP + scoring
- `lib/app_state.dart` — salles & réservations
- `lib/screens/` — IA, salles, résas, QR, check-in

Aucune clé API externe : l’IA tourne 100% on-device.
