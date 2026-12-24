import 'package:flutter/material.dart' hide Text;

import 'leds_atelier.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Page LED : les 8 LED allumées ou éteintes d'un coup, ou une par une.
class PanneauLeds extends StatelessWidget {
  const PanneauLeds({super.key, required this.leds});

  final LedsAtelier leds;

  static Color _teinte(String nom) {
    final (r, g, b) = LedsAtelier.couleurs[nom]!;
    return Color.fromARGB(255, r, g, b);
  }

  void _essayer(Future<void> f) => f.ignore(); // l'erreur est affichée sur la page

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: leds,
      builder: (context, _) {
        final libre = leds.libre;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('LED', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              !leds.connecte
                  ? 'Non connecté : voir le module Liaison.'
                  : leds.cerveau.partieLancee
                      ? 'Partie lancée : arrête-la (Cerveau du jeu) pour piloter les LED.'
                      : leds.prises
                          ? 'Les LED sont commandées par cette page.'
                          : 'Les LED affichent le statut. Un clic les prend en main.',
              style: const TextStyle(color: C.texteFaible),
            ),
            const SizedBox(height: 16),
            Wrap(spacing: 10, runSpacing: 8, children: [
              FilledButton.icon(
                onPressed: libre ? () => _essayer(leds.regler(0, true)) : null,
                icon: const Icon(Icons.lightbulb),
                label: const Text('Tout allumer'),
              ),
              OutlinedButton.icon(
                onPressed: libre ? () => _essayer(leds.regler(0, false)) : null,
                icon: const Icon(Icons.lightbulb_outline),
                label: const Text('Tout éteindre'),
              ),
              TextButton(
                onPressed: libre ? () => _essayer(leds.rendre()) : null,
                child: const Text('Rendre au statut'),
              ),
            ]),
            const SizedBox(height: 20),
            Wrap(spacing: 14, runSpacing: 14, children: [
              for (var i = 0; i < 8; i++) _led(i, libre),
            ]),
            const SizedBox(height: 8),
            const Text('LED 1 côté Blancs, LED 8 côté Noirs.',
                style: TextStyle(color: C.texteFaible, fontSize: 12)),
            const SizedBox(height: 20),
            Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
              const Text('Couleur'),
              for (final nom in LedsAtelier.couleurs.keys)
                ChoiceChip(
                  avatar: CircleAvatar(backgroundColor: _teinte(nom)),
                  label: Text(nom),
                  showCheckmark: false,
                  selected: leds.couleur == nom,
                  onSelected: (_) => leds.choisirCouleur(nom),
                ),
            ]),
            if (leds.erreur != null) ...[
              const SizedBox(height: 12),
              Text(leds.erreur!, style: const TextStyle(color: C.ecart)),
            ],
          ],
        );
      },
    );
  }

  Widget _led(int i, bool libre) {
    final nom = leds.etat[i];
    return Tooltip(
      message: tr(nom == null ? 'Allumer la LED ${i + 1}' : 'Éteindre la LED ${i + 1}'),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: libre ? () => _essayer(leds.regler(i + 1, nom == null)) : null,
        child: Opacity(
          opacity: libre ? 1 : 0.4,
          child: Container(
            width: 64,
            height: 64,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: nom == null ? C.surface2 : _teinte(nom),
              border: Border.all(color: nom == null ? C.bord : C.texte, width: 2),
            ),
            child: Text('${i + 1}',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: nom == null || nom == 'bleu' || nom == 'rouge' ? Colors.white : Colors.black)),
          ),
        ),
      ),
    );
  }
}
