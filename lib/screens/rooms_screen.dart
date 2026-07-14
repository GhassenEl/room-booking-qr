import 'package:flutter/material.dart';
import '../app_state.dart';

class RoomsScreen extends StatelessWidget {
  const RoomsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppStateScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Salles')),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: state.rooms.length,
        separatorBuilder: (_, i) => const SizedBox(height: 10),
        itemBuilder: (context, i) {
          final r = state.rooms[i];
          return Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              leading: CircleAvatar(
                backgroundColor: const Color(0xFFCCFBF1),
                foregroundColor: const Color(0xFF0F766E),
                child: Text('${r.capacity}'),
              ),
              title: Text(r.name, style: const TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                '${r.building} · étage ${r.floor}\n'
                '${[
                  if (r.hasProjector) 'projecteur',
                  if (r.hasVisio) 'visio',
                  ...r.amenities.take(2),
                ].join(' · ')}',
              ),
              isThreeLine: true,
            ),
          );
        },
      ),
    );
  }
}
