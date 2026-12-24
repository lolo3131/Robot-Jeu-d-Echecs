import 'package:flutter/material.dart' hide Text;

import 'liaison.dart';
import 'outils_firmware.dart';
import 'theme_atelier.dart';
import '../commun/i18n.dart';

/// Fonction 5 : fabriquer le firmware, le téléverser en USB (première fois),
/// puis le mettre à jour sans fil par Bluetooth.
class PanneauFirmware extends StatefulWidget {
  const PanneauFirmware({super.key, required this.outils, required this.liaison});

  final OutilsFirmware outils;
  final Liaison liaison;

  @override
  State<PanneauFirmware> createState() => _PanneauFirmwareState();
}

class _PanneauFirmwareState extends State<PanneauFirmware> {
  String? port;

  OutilsFirmware get outils => widget.outils;
  Liaison get liaison => widget.liaison;

  @override
  void initState() {
    super.initState();
    if (outils.cliPresent == null) outils.verifier();
  }

  void _lancer(Future<Object?> Function() f) {
    f().catchError((Object _) => null);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([outils, liaison]),
      builder: (context, _) {
        final pret = outils.cliPresent == true && outils.coeurEsp32 == true;
        final libre = !outils.occupe && liaison.progressionOta == null;
        if (port != null && !outils.ports.contains(port)) port = null;
        return ListView(
          padding: const EdgeInsets.all(20),
          children: [
            const Text('Firmware de l\'ESP32',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 14),
            _Etape(
              numero: 1,
              titre: 'Outils de fabrication',
              etat: outils.cliPresent == null
                  ? 'vérification…'
                  : pret
                      ? 'arduino-cli et cœur ESP32 installés'
                      : outils.cliPresent == true
                          ? 'arduino-cli présent, cœur ESP32 manquant'
                          : 'à installer (arduino-cli + cœur ESP32, quelques centaines de Mo)',
              bon: pret,
              actions: [
                OutlinedButton(
                    onPressed: libre ? () => _lancer(outils.verifier) : null,
                    child: const Text('Vérifier')),
                if (!pret)
                  FilledButton(
                      onPressed: libre ? () => _lancer(outils.installer) : null,
                      child: const Text('Installer les outils')),
              ],
            ),
            _Etape(
              numero: 2,
              titre: 'Compiler',
              etat: outils.tailleBinaire == null
                  ? 'pas encore compilé — ${OutilsFirmware.croquis.path}'
                  : '${(outils.tailleBinaire! / 1024).toStringAsFixed(0)} ko'
                      '${outils.derniereCompilation == null ? '' : ' · ${_heure(outils.derniereCompilation!)}'}',
              bon: outils.tailleBinaire != null,
              actions: [
                FilledButton(
                    onPressed: pret && libre ? () => _lancer(outils.compiler) : null,
                    child: const Text('Compiler')),
              ],
            ),
            _Etape(
              numero: 3,
              titre: 'Première fois : téléverser par câble USB',
              etat: outils.ports.isEmpty
                  ? 'aucun ESP32 branché en USB'
                  : '${outils.ports.length} port(s) USB détecté(s)',
              bon: outils.ports.isNotEmpty,
              actions: [
                OutlinedButton(
                    onPressed: outils.listerPorts, child: const Text('Rechercher les ports')),
                if (outils.ports.isNotEmpty)
                  DropdownButton<String>(
                    value: port,
                    hint: const Text('port'),
                    items: [
                      for (final p in outils.ports)
                        DropdownMenuItem(value: p, child: Text(p.replaceFirst('/dev/', ''))),
                    ],
                    onChanged: (v) => setState(() => port = v),
                  ),
                FilledButton(
                    onPressed: libre && outils.tailleBinaire != null && outils.ports.isNotEmpty
                        ? () => _lancer(() => outils.televerser(port))
                        : null,
                    child: const Text('Téléverser')),
              ],
            ),
            _Etape(
              numero: 4,
              titre: 'Ensuite : mise à jour sans fil (Bluetooth)',
              etat: liaison.progressionOta != null
                  ? 'en cours… ${(liaison.progressionOta! * 100).toStringAsFixed(0)} %'
                  : liaison.otaPossible
                      ? 'échiquier connecté : ${liaison.versionEchiquier ?? 'version inconnue'}'
                      : 'connecter le vrai échiquier (module Liaison)',
              bon: liaison.otaPossible,
              actions: [
                FilledButton(
                    onPressed: liaison.otaPossible && outils.tailleBinaire != null && libre
                        ? () => _lancer(() => liaison.mettreAJour(OutilsFirmware.binaire))
                        : null,
                    child: const Text('Mettre à jour')),
              ],
              progression: liaison.progressionOta,
            ),
            if (outils.tache != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(children: [
                  const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)),
                  const SizedBox(width: 10),
                  Text('${outils.tache}… (détail dans le journal)'),
                ]),
              ),
          ],
        );
      },
    );
  }

  static String _heure(DateTime h) {
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(h.day)}/${deux(h.month)} ${deux(h.hour)}:${deux(h.minute)}';
  }
}

class _Etape extends StatelessWidget {
  const _Etape({
    required this.numero,
    required this.titre,
    required this.etat,
    required this.bon,
    required this.actions,
    this.progression,
  });

  final int numero;
  final String titre;
  final String etat;
  final bool bon;
  final List<Widget> actions;
  final double? progression;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bon ? C.texte : C.bord, width: 1.5),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: bon ? C.texte : C.bord,
            child: Text('$numero',
                style: TextStyle(color: bon ? Colors.black : C.texte, fontWeight: FontWeight.w800)),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titre, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(etat, style: const TextStyle(color: C.texteFaible)),
                if (progression != null) ...[
                  const SizedBox(height: 8),
                  LinearProgressIndicator(value: progression),
                ],
                const SizedBox(height: 10),
                Wrap(spacing: 10, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: actions),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
