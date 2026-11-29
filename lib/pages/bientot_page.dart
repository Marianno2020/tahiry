import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../widgets/tahiry_widgets.dart';

/// Écran provisoire pour les sections pas encore réalisées.
class BientotPage extends StatelessWidget {
  final String titre;
  final IconData icone;
  const BientotPage({super.key, required this.titre, required this.icone});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const TahiryHeader(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icone, size: 64, color: kBleu),
                const SizedBox(height: 12),
                Text(titre,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 4),
                const Text('Cet écran arrive bientôt.',
                    style: TextStyle(color: Colors.black54)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
