import 'package:flutter/material.dart';

/// Shown for treks above 3000 m.
class AltitudeWarningCard extends StatelessWidget {
  const AltitudeWarningCard({super.key, required this.altitudeM});
  final int altitudeM;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.orange.shade50,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orange.shade800),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'High altitude: up to $altitudeM m. Altitude sickness is possible above 3000 m. '
              'Climb slowly (max ~500 m sleeping height per day), drink plenty of water, '
              'rest a day to acclimatise, and descend at once if you get a bad headache, '
              'vomiting, confusion or breathlessness at rest.',
              style: TextStyle(color: Colors.orange.shade900),
            ),
          ),
        ]),
      ),
    );
  }
}
