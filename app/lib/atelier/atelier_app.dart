import 'dart:io' show File;

import 'package:flutter/material.dart' hide Text;
import 'package:universal_ble/universal_ble.dart';

import 'cases.dart';
import 'cerveau.dart';
import 'chemins.dart';
import 'disposition.dart';
import 'executeur.dart';
import 'itineraire.dart';
import 'journal.dart';
import 'leds_atelier.dart';
import 'liaison.dart';
import 'montage.dart';
import 'outils_firmware.dart';
import 'panneau_aimant.dart';
import 'panneau_cerveau.dart';
import 'panneau_contacts.dart';
import 'panneau_firmware.dart';
import 'panneau_leds.dart';
import 'panneau_mouvement.dart';
import 'pilote.dart';
import 'profil.dart';
import 'plateau_simule.dart';
import 'simulateur.dart';
import 'theme_atelier.dart';
import 'traducteur.dart';
import '../commun/i18n.dart';
import '../lichess/api_lichess.dart';
import '../lichess/compte_lichess.dart';
import '../lichess/jeu_lichess.dart';

/// Appli Mac d'atelier : construction et débogage de l'échiquier ECHECS.
class AtelierApp extends StatefulWidget {
  const AtelierApp({super.key});

  @override
  State<AtelierApp> createState() => _AtelierAppState();
}

class _AtelierAppState extends State<AtelierApp> {
  final Journal journal = Journal();
  final SimulateurEsp32 simulateur = SimulateurEsp32();
  late final Liaison liaison = Liaison(journal, simulateur);
  late final OutilsFirmware outils = OutilsFirmware(journal);
  final Disposition disposition = Disposition()..charger();
  final Profil profil = Profil()..charger();
  late final Executeur executeur = Executeur(liaison, profil, journal);
  late final Cerveau cerveau = Cerveau(liaison, executeur, profil, journal, outils);
  late final EssaiItineraire essai = EssaiItineraire(liaison, executeur, profil);
  late final CapteursCases capteurs = CapteursCases(liaison, profil, journal);
  late final Montage montage = Montage(liaison, executeur, profil, capteurs, cerveau, journal);
  late final TraducteurChessLink traducteur = TraducteurChessLink(liaison, cerveau, executeur, journal);
  late final LedsAtelier leds = LedsAtelier(liaison, cerveau);
  late final JeuLichess jeuLichess = JeuLichess(
    cerveau,
    CompteLichess(ApiLichess(), File('${Chemins.maison}/Library/Application Support/fr.laurent.echecs/lichess.json')),
    fichierPartie: File('${Chemins.atelier.path}/lichess_partie.json'),
    empechement: () => !(liaison.etat == EtatLiaison.connecte && liaison.uartDisponible)
        ? 'Connecter d\'abord l\'échiquier'
        : executeur.enCours
            ? 'Patientez, le robot travaille'
            : null,
    robotPret: () => liaison.etat == EtatLiaison.connecte && liaison.uartDisponible,
  );
  late final Pilote pilote = Pilote(liaison, journal, outils, disposition)
    ..executeur = executeur
    ..leds = leds
    ..profil = profil
    ..cerveau = cerveau
    ..essai = essai
    ..capteurs = capteurs
    ..montage = montage
    ..traducteur = traducteur;

  @override
  void initState() {
    super.initState();
    journal.demarrer();
    cerveau.reglages.charger();
    // Calibrage des 4 coins mémorisé dans l'ESP32 ; s'il n'y en a pas encore, l'atelier envoie le sien.
    profil.versEchiquier = (l) => liaison.envoyer(l).catchError((Object e) {
          journal.erreur('Calibrage non enregistré dans l\'échiquier : $e');
        });
    liaison.surCoins = (l) {
      if (l == 'COINS AUCUN') {
        if (!(liaison.appareil?.simule ?? false)) profil.envoyerCoinsSiComplets();
      } else {
        profil.recevoirCoins(l);
      }
    };
    liaison.demarrer();
    pilote.demarrer();
    jeuLichess.demarrer();
  }

  @override
  void dispose() {
    pilote.dispose();
    leds.dispose();
    jeuLichess.dispose();
    cerveau.dispose();
    essai.dispose();
    traducteur.dispose();
    montage.dispose();
    capteurs.dispose();
    executeur.dispose();
    outils.dispose();
    liaison.dispose();
    simulateur.dispose();
    journal.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AvecLangue(builder: (context) => MaterialApp(
      locale: locale,
      localizationsDelegates: delegues,
      supportedLocales: languesGerees,
      title: 'ECHECS Atelier',
      debugShowCheckedModeBanner: false,
      theme: C.theme(),
      home: PageAtelier(
          liaison: liaison,
          journal: journal,
          pilote: pilote,
          outils: outils,
          disposition: disposition,
          executeur: executeur,
          profil: profil,
          cerveau: cerveau,
          essai: essai,
          capteurs: capteurs,
          montage: montage,
          traducteur: traducteur,
          leds: leds,
          jeuLichess: jeuLichess),
    ));
  }
}

class PageAtelier extends StatelessWidget {
  const PageAtelier({
    super.key,
    required this.liaison,
    required this.journal,
    required this.pilote,
    required this.outils,
    required this.disposition,
    required this.executeur,
    required this.profil,
    required this.cerveau,
    required this.essai,
    required this.capteurs,
    required this.montage,
    required this.traducteur,
    required this.leds,
    required this.jeuLichess,
  });

  final Liaison liaison;
  final Journal journal;
  final Pilote pilote;
  final OutilsFirmware outils;
  final Disposition disposition;
  final Executeur executeur;
  final Profil profil;
  final Cerveau cerveau;
  final EssaiItineraire essai;
  final CapteursCases capteurs;
  final Montage montage;
  final TraducteurChessLink traducteur;
  final LedsAtelier leds;
  final JeuLichess jeuLichess;

  Widget _module(int m) => switch (m) {
        1 => PanneauSimule(liaison: liaison),
        2 => PanneauFirmware(outils: outils, liaison: liaison),
        3 => PanneauMouvement(
            liaison: liaison, executeur: executeur, profil: profil, cerveau: cerveau, essai: essai),
        4 => PanneauAimant(liaison: liaison, executeur: executeur, profil: profil),
        5 => PanneauCerveau(cerveau: cerveau, liaison: liaison, executeur: executeur, jeu: jeuLichess),
        6 => PanneauCases(capteurs: capteurs, liaison: liaison),
        7 => PanneauMontage(montage: montage, executeur: executeur),
        8 => PanneauContacts(liaison: liaison),
        9 => PanneauLeds(leds: leds),
        _ => ListenableBuilder(
            listenable: Listenable.merge([liaison, pilote]),
            builder: (context, _) => _PanneauLiaison(liaison: liaison, pilote: pilote),
          ),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ValueListenableBuilder<int>(
            valueListenable: pilote.module,
            builder: (context, module, _) => _BarreModules(
              actif: module,
              choisir: (m) => pilote.module.value = m,
            ),
          ),
          Expanded(
            child: Divise(
              disposition: disposition,
              module: ValueListenableBuilder<int>(
                    valueListenable: pilote.module,
                    builder: (context, module, _) => _module(module),
              ),
              journal: ListenableBuilder(
                listenable: Listenable.merge([journal, disposition, traducteur]),
                builder: (context, _) =>
                    _PanneauJournal(journal: journal, disposition: disposition, traducteur: traducteur),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Colonne de gauche : logo et liste des modules.
class _BarreModules extends StatelessWidget {
  const _BarreModules({required this.actif, required this.choisir});

  final int actif;
  final ValueChanged<int> choisir;

  static const _modules = [
    (Icons.bluetooth, 'Liaison'),
    (Icons.grid_on, 'Échiquier simulé'),
    (Icons.memory, 'Firmware'),
    (Icons.open_with, 'Mouvement'),
    (Icons.bolt, 'Électroaimant'),
    (Icons.psychology, 'Cerveau du jeu'),
    (Icons.sensors, 'Cases'),
    (Icons.handyman, 'Montage'),
    (Icons.sensor_door, 'Contacts'),
    (Icons.lightbulb_outline, 'LED'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 210,
      color: C.barre,
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(child: Image.asset('assets/heaume_blanc.png', height: 72)),
          const SizedBox(height: 12),
          Center(
            child: Image.asset('assets/titre_echecs.png', width: 170, semanticLabel: 'ECHECS'),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text('atelier',
                style: TextStyle(color: Colors.white70, letterSpacing: 4)),
          ),
          const SizedBox(height: 28),
          for (var i = 0; i < _modules.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: i == actif ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => choisir(i),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    child: Row(
                      children: [
                        Icon(_modules[i].$1,
                            size: 18, color: i == actif ? Colors.black : Colors.white),
                        const SizedBox(width: 8),
                        Text(_modules[i].$2,
                            style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: i == actif ? Colors.black : Colors.white)),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          const Spacer(),
          const Text('Pilotable par Claude',
              style: TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }
}

class _PanneauLiaison extends StatelessWidget {
  const _PanneauLiaison({required this.liaison, required this.pilote});

  final Liaison liaison;
  final Pilote pilote;

  @override
  Widget build(BuildContext context) {
    final connecte = liaison.etat == EtatLiaison.connecte;
    final btOk = liaison.disponibilite == AvailabilityState.poweredOn;
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Liaison avec l\'échiquier',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _Indicateur(
                titre: 'Bluetooth du Mac',
                valeur: liaison.disponibilite.name,
                bon: btOk,
              ),
              _Indicateur(
                titre: 'Liaison',
                valeur: switch (liaison.etat) {
                  EtatLiaison.deconnecte => 'déconnecté',
                  EtatLiaison.connexion => 'connexion…',
                  EtatLiaison.connecte => liaison.appareil?.nom ?? 'connecté',
                },
                bon: connecte,
              ),
              _Indicateur(
                titre: 'Signal (RSSI)',
                valeur: liaison.rssi == null ? '—' : '${liaison.rssi} dBm',
                bon: (liaison.rssi ?? -999) > -80,
                barres: _barres(liaison.rssi),
              ),
              _Indicateur(
                titre: 'Temps de réponse',
                valeur: liaison.latenceMs == null
                    ? '—'
                    : '${liaison.latenceMs!.toStringAsFixed(1)} ms',
                bon: liaison.latenceMs != null && liaison.latenceMs! < 100,
              ),
              _Indicateur(
                titre: 'Service ECHECS',
                valeur: liaison.uartDisponible ? 'présent' : 'absent',
                bon: liaison.uartDisponible,
              ),
              _Indicateur(
                titre: 'Dernier ordre de Claude',
                valeur: pilote.derniereCommande == null
                    ? 'aucun'
                    : '${pilote.derniereCommandeTexte} · ${_heure(pilote.derniereCommande!)}',
                bon: pilote.derniereCommande != null,
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FilledButton.icon(
                onPressed: liaison.enRecherche
                    ? liaison.arreterRecherche
                    : () => liaison.rechercher(),
                icon: Icon(liaison.enRecherche ? Icons.stop : Icons.search),
                label: Text(liaison.enRecherche ? 'Arrêter' : 'Rechercher'),
              ),
              OutlinedButton.icon(
                onPressed: connecte ? liaison.deconnecter : null,
                icon: const Icon(Icons.link_off),
                label: const Text('Déconnecter'),
              ),
              OutlinedButton.icon(
                onPressed: connecte && liaison.uartDisponible
                    ? () => liaison.mesurerLatence()
                    : null,
                icon: const Icon(Icons.timer_outlined),
                label: const Text('Mesurer le temps de réponse'),
              ),
              Row(mainAxisSize: MainAxisSize.min, children: [
                const Text('Seulement ECHECS'),
                Switch(
                  value: liaison.seulementEchecs,
                  onChanged: liaison.filtrerEchecs,
                ),
              ]),
            ],
          ),
          if (liaison.enRecherche) const LinearProgressIndicator(minHeight: 2),
          const SizedBox(height: 10),
          Expanded(
            child: Card(
              margin: EdgeInsets.zero,
              color: C.surface,
              child: liaison.appareilsTries.isEmpty
                  ? const Center(
                      child: Text('Aucun appareil. Lance une recherche.',
                          style: TextStyle(color: C.texteFaible)))
                  : ListView.separated(
                      itemCount: liaison.appareilsTries.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, i) {
                        final a = liaison.appareilsTries[i];
                        final estConnecte =
                            connecte && liaison.appareil?.id == a.id;
                        return ListTile(
                          dense: true,
                          leading: Icon(
                            a.estEchecs ? Icons.grid_on : Icons.bluetooth,
                            color: a.estEchecs ? C.texte : C.texteFaible,
                          ),
                          title: Text(a.nom,
                              style: TextStyle(
                                  fontWeight: a.estEchecs
                                      ? FontWeight.w800
                                      : FontWeight.w500)),
                          subtitle: Text(a.id,
                              style: const TextStyle(
                                  fontFamily: 'Menlo', fontSize: 11)),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _BarresSignal(n: _barres(a.rssi)),
                              const SizedBox(width: 6),
                              SizedBox(
                                width: 64,
                                child: Text(
                                    a.rssi == null ? '—' : '${a.rssi} dBm',
                                    textAlign: TextAlign.right),
                              ),
                              const SizedBox(width: 12),
                              estConnecte
                                  ? const Chip(label: Text('connecté'))
                                  : OutlinedButton(
                                      onPressed: liaison.etat ==
                                              EtatLiaison.connexion
                                          ? null
                                          : () => liaison
                                              .connecter(a.id)
                                              .catchError((Object _) {}),
                                      child: const Text('Connecter'),
                                    ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 6),
          Text('Pilotage : ${Chemins.pilote.path}',
              style: const TextStyle(fontSize: 11, color: C.texteFaible)),
        ],
      ),
    );
  }

  static int _barres(int? rssi) {
    if (rssi == null) return 0;
    if (rssi > -60) return 4;
    if (rssi > -70) return 3;
    if (rssi > -80) return 2;
    if (rssi > -90) return 1;
    return 0;
  }

  static String _heure(DateTime h) {
    String deux(int n) => n.toString().padLeft(2, '0');
    return '${deux(h.hour)}:${deux(h.minute)}:${deux(h.second)}';
  }
}

class _Indicateur extends StatelessWidget {
  const _Indicateur({
    required this.titre,
    required this.valeur,
    required this.bon,
    this.barres,
  });

  final String titre;
  final String valeur;
  final bool bon;
  final int? barres;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: C.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: bon ? C.texte : C.bord, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(titre, style: const TextStyle(fontSize: 12, color: C.texteFaible)),
          const SizedBox(height: 4),
          Row(
            children: [
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bon ? C.texte : Colors.transparent,
                  border: Border.all(color: C.texte),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(valeur,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w700)),
              ),
              if (barres != null) _BarresSignal(n: barres!),
            ],
          ),
        ],
      ),
    );
  }
}

class _BarresSignal extends StatelessWidget {
  const _BarresSignal({required this.n});

  final int n;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (var i = 0; i < 4; i++)
          Container(
            width: 4,
            height: 5.0 + i * 4,
            margin: const EdgeInsets.only(left: 2),
            color: i < n ? C.texte : C.bord,
          ),
      ],
    );
  }
}

class _PanneauJournal extends StatelessWidget {
  const _PanneauJournal({required this.journal, required this.disposition, required this.traducteur});

  final Journal journal;
  final Disposition disposition;
  final TraducteurChessLink traducteur;

  @override
  Widget build(BuildContext context) {
    final lignes = journal.lignes.reversed.toList();
    return Container(
      color: C.journal,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 8, 4),
            child: Row(
              children: [
                const Text('Journal',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.w700)),
                const SizedBox(width: 12),
                Tooltip(
                  message: tr('Trames ChessLink qu\'échangerait l\'ESP32 en mode traducteur avec chess.com (simulé)'),
                  child: FilterChip(
                    label: const Text('ChessLink', style: TextStyle(fontSize: 12)),
                    selected: traducteur.actif,
                    onSelected: traducteur.activer,
                    visualDensity: VisualDensity.compact,
                  ),
                ),
                const Spacer(),
                IconButton(
                  tooltip: disposition.axe == Axis.vertical
                      ? tr('Mettre les panneaux côte à côte')
                      : tr('Empiler les panneaux'),
                  onPressed: disposition.basculerAxe,
                  icon: Icon(
                      disposition.axe == Axis.vertical
                          ? Icons.vertical_split
                          : Icons.horizontal_split,
                      size: 18,
                      color: Colors.white70),
                ),
                IconButton(
                  tooltip: tr('Échanger les deux panneaux'),
                  onPressed: disposition.permuter,
                  icon: const Icon(Icons.swap_horiz, size: 18, color: Colors.white70),
                ),
                TextButton(
                  onPressed: journal.effacer,
                  child: const Text('Effacer',
                      style: TextStyle(color: Colors.white70)),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              itemCount: lignes.length,
              itemBuilder: (context, i) {
                final l = lignes[i];
                final couleur = switch (l.niveau) {
                  Niveau.erreur => const Color(0xFFFF8A80),
                  Niveau.envoi => const Color(0xFF9EC9FF),
                  Niveau.recu => const Color(0xFFB9F6CA),
                  Niveau.pilote => const Color(0xFFFFE082),
                  Niveau.info => Colors.white70,
                  Niveau.chessLink => const Color(0xFFE1BEE7),
                };
                return SelectableText(
                  '${l.heureTexte} ${l.prefixe} ${tr(l.texte)}',
                  style: TextStyle(
                      fontFamily: 'Menlo', fontSize: 12, color: couleur),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
