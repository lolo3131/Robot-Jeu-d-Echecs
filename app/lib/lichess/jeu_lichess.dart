/// Le jeu en ligne sur Lichess, commun à l'appli Android et à l'atelier Mac :
/// recherche et défis, puis accord permanent entre la partie de Lichess (qui fait foi)
/// et l'échiquier. Le robot joue les coups de l'adversaire, les capteurs lisent les nôtres.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:chess/chess.dart' as ch;
import 'package:flutter/foundation.dart';

import '../atelier/cerveau.dart';
import '../atelier/liaison.dart';
import 'api_lichess.dart';
import 'compte_lichess.dart';

/// Cadences proposées (minutes, secondes ajoutées par coup).
const List<(int, int)> cadencesRecherche = [(10, 0), (10, 5), (15, 10), (30, 0), (30, 20)];
const List<(int, int)> cadencesDefi = [(5, 0), (5, 3), (10, 0), (10, 5), (15, 10), (30, 0), (30, 20)];

/// Un défi reçu d'un autre joueur.
class DefiRecu {
  DefiRecu(this.id, this.joueur, this.classement, this.cadence, this.classee, this.tempsReel);

  final String id;
  final String joueur;
  final int? classement;
  final String cadence;
  final bool classee;
  final bool tempsReel;
}

/// La partie en ligne telle que Lichess la décrit.
class PartieLigne {
  PartieLigne(this.id, this.jeSuisBlanc, this.adversaire);

  final String id;
  final bool jeSuisBlanc;
  String adversaire;
  bool classee = false;

  /// Le premier message complet de la partie est arrivé.
  bool recue = false;

  List<String> uci = const [];
  List<String> san = const [];
  int blancsMs = 0, noirsMs = 0;
  DateTime recuLe = DateTime.now();
  String statut = 'started';
  String? vainqueur; // white, black
  bool nulleProposeeParAdversaire = false;
  bool nulleProposeeParMoi = false;

  /// L'adversaire est parti : secondes avant de pouvoir réclamer la victoire.
  int? victoireDansS;
  DateTime? _partiLe;

  bool get enCours => statut == 'created' || statut == 'started';

  int? get victoireReclamableDans => victoireDansS == null || _partiLe == null
      ? null
      : math.max(0, victoireDansS! - DateTime.now().difference(_partiLe!).inSeconds);

  /// Temps restant affiché : celui du camp au trait s'écoule à partir du deuxième coup.
  int temps(bool blanc) {
    var t = blanc ? blancsMs : noirsMs;
    if (statut == 'started' && uci.length >= 2 && uci.length.isEven == blanc) {
      t -= DateTime.now().difference(recuLe).inMilliseconds;
    }
    return math.max(0, t);
  }

  String get texteFin {
    final camp = vainqueur == 'white' ? 'blancs' : 'noirs';
    final gagne = vainqueur == null ? '' : ' : victoire des $camp';
    return switch (statut) {
      'mate' => 'Échec et mat$gagne',
      'resign' => 'Abandon$gagne',
      'outoftime' => vainqueur == null ? 'Temps écoulé : partie nulle' : 'Temps écoulé$gagne',
      'timeout' => vainqueur == null ? 'Adversaire parti : partie nulle' : 'Adversaire parti$gagne',
      'draw' => 'Partie nulle',
      'stalemate' => 'Pat : partie nulle',
      'aborted' => 'Partie annulée',
      'noStart' => 'Partie non commencée$gagne',
      _ => 'Partie terminée$gagne',
    };
  }

  bool? get vainqueurBlanc => vainqueur == null ? null : vainqueur == 'white';
}

class JeuLichess extends ChangeNotifier {
  JeuLichess(
    this.cerveau,
    this.compte, {
    required this.fichierPartie,
    required this.empechement,
    required this.robotPret,
    this.preparer,
    this.surDebut,
    this.surFermeture,
    this.delaiReprise = const Duration(seconds: 2),
  }) {
    cerveau.addListener(_surCerveau);
    cerveau.liaison.addListener(_planifier);
    cerveau.executeur.addListener(_planifier);
  }

  final Cerveau cerveau;
  final CompteLichess compte;
  ApiLichess get api => compte.api;

  /// De quoi retrouver la partie et les pièces prises si l'appli est relancée.
  final File fichierPartie;

  /// Pourquoi on ne peut pas lancer une partie maintenant (null : on peut).
  final String? Function() empechement;

  /// L'échiquier peut bouger ses pièces (relié, mis à l'origine, pas en pause).
  final bool Function() robotPret;

  /// Mise à l'origine du chariot avant de chercher une partie.
  final Future<void> Function()? preparer;

  /// Appelé quand une partie commence ou reprend.
  final void Function()? surDebut;

  /// Appelé quand la partie terminée quitte l'échiquier.
  final void Function()? surFermeture;

  final Duration delaiReprise;

  PartieLigne? partie;
  final List<DefiRecu> defis = [];

  /// Partie en cours sur Lichess, pas encore affichée sur l'échiquier.
  Map<String, dynamic>? aReprendre;

  /// Ce qu'on attend (adversaire, ami), ou null.
  String? attente;

  /// Dernier message à montrer au joueur.
  String? message;

  bool connexionEnCours = false;

  bool get connecte => compte.connecte;
  String? get pseudo => compte.pseudo;
  bool get partieEnCours => partie?.enCours ?? false;

  FluxLichess? _salon;
  bool _salonVoulu = false;
  Future<void>? _ouverture;
  bool _ecran = false; // l'écran « en ligne » est ouvert : une partie qui commence s'affiche
  FluxLichess? _fluxPartie;
  FluxLichess? _fluxAttente;
  Completer<void>? _annulationConnexion;
  Timer? _horloge;
  Timer? _reprise;
  Timer? _repriseSalon;
  Timer? _envoiPlusTard;
  int _echecs = 0;
  bool _ferme = false;
  final Set<String> _finies = {};

  bool _planifie = false;
  bool _robotOccupe = false;
  int? _envoi; // index du coup en cours d'envoi
  int _envoye = -1; // dernier index accepté par Lichess
  int? _echecRobot; // index du coup que le robot n'a pas pu commencer
  String? _enregistre;

  // ---------- Compte ----------

  Future<void> demarrer() async {
    compte.charger();
    if (!connecte) {
      _oublierPartie();
      notifyListeners();
      return;
    }
    // Partie peut-être laissée en cours : pas d'aide de Stockfish avant d'avoir vérifié.
    if (fichierPartie.existsSync() &&
        DateTime.now().difference(fichierPartie.lastModifiedSync()) < const Duration(hours: 3)) {
      cerveau.partieEnLigne = true;
    }
    notifyListeners();
    await verifier();
  }

  /// Demande à Lichess s'il reste une partie en temps réel à terminer.
  Future<void> verifier() async {
    if (!connecte || partieEnCours) return;
    try {
      final liste = await api.partiesEnCours();
      aReprendre = liste.where(_jouable).firstOrNull;
      cerveau.partieEnLigne = aReprendre != null;
      if (aReprendre == null) _oublierPartie();
    } on ErreurLichess catch (e) {
      message = e.message;
      if (e.code == 401) await deconnecterCompte();
    }
    notifyListeners();
  }

  static bool _jouable(Map<String, dynamic> p) {
    final variante = p['variant'];
    final compat = p['compat'];
    return p['speed'] != 'correspondence' &&
        (variante == null || (variante is Map ? variante['key'] : variante) == 'standard') &&
        (compat is! Map || compat['board'] != false);
  }

  Future<void> connecterCompte(Navigateur navigateur) async {
    if (connexionEnCours) return;
    connexionEnCours = true;
    message = null;
    final annulation = Completer<void>();
    _annulationConnexion = annulation;
    notifyListeners();
    try {
      await compte.connecter(navigateur, annulation.future);
      connexionEnCours = false;
      await ouvrirSalon();
    } catch (e) {
      message = e is ErreurLichess ? e.message : 'Connexion à Lichess impossible : $e';
    } finally {
      connexionEnCours = false;
      _annulationConnexion = null;
      notifyListeners();
    }
  }

  void annulerConnexion() {
    final a = _annulationConnexion;
    if (a != null && !a.isCompleted) a.complete();
  }

  Future<void> deconnecterCompte() async {
    if (partieEnCours) {
      message = 'Terminer d\'abord la partie en cours';
      notifyListeners();
      return;
    }
    _salonVoulu = false;
    _arreterAttente();
    _salon?.fermer();
    _salon = null;
    defis.clear();
    aReprendre = null;
    await compte.deconnecter();
    cerveau.partieEnLigne = false;
    _oublierPartie();
    notifyListeners();
  }

  // ---------- Salon : événements du compte ----------

  /// Écoute les défis reçus et les débuts de partie. [ecran] : appelé par l'écran « en ligne ».
  Future<void> ouvrirSalon({bool ecran = true}) {
    _salonVoulu = true;
    if (ecran) _ecran = true;
    if (_salon != null || !connecte || _ferme) return Future<void>.value();
    return _ouverture ??= _ouvrirSalon().whenComplete(() => _ouverture = null);
  }

  Future<void> _ouvrirSalon() async {
    try {
      final flux = await api.evenements();
      if (!_salonVoulu || _ferme) {
        flux.fermer();
        return;
      }
      _salon = flux;
      defis.clear(); // Lichess renvoie les défis et les parties à l'ouverture
      flux.evenements.listen(_surEvenement, onDone: () {
        if (_salon != flux) return;
        _salon = null;
        _rouvrirSalon();
      });
    } on ErreurLichess catch (e) {
      message = e.message;
      if (e.code == 401) {
        _salonVoulu = false;
        compte.api.jeton = null;
      } else {
        _rouvrirSalon();
      }
    } finally {
      notifyListeners();
    }
  }

  void _rouvrirSalon() {
    _repriseSalon?.cancel();
    if (!_salonVoulu || _ferme) return;
    _repriseSalon = Timer(delaiReprise * 3, () => ouvrirSalon(ecran: false));
  }

  /// Quitte l'écran en ligne : on reste à l'écoute seulement s'il y a une partie ou une attente.
  void quitterSalon() {
    _ecran = false;
    if (partieEnCours) return;
    _fermerSalon();
    // Appelé pendant la fermeture d'un écran : prévenir juste après.
    scheduleMicrotask(notifyListeners);
  }

  void _fermerSalon() {
    _salonVoulu = false;
    _arreterAttente();
    _repriseSalon?.cancel();
    _salon?.fermer();
    _salon = null;
    defis.clear();
  }

  void _surEvenement(Map<String, dynamic> e) {
    switch (e['type']) {
      case 'gameStart':
        final g = e['game'] as Map<String, dynamic>;
        final id = '${g['gameId'] ?? g['id']}';
        if (partie?.id == id || _finies.contains(id)) return;
        if (!_jouable(g)) {
          if (g['speed'] != 'correspondence') {
            message = 'Une partie Lichess en cours ne peut pas se jouer sur l\'échiquier';
            notifyListeners();
          }
          return;
        }
        if (partieEnCours) return;
        if (!_ecran) {
          // Le joueur est ailleurs (partie sur place…) : la partie est seulement proposée.
          aReprendre = g;
          cerveau.partieEnLigne = true;
          notifyListeners();
          return;
        }
        _rejoindre(g);
      case 'challenge':
        final d = e['challenge'] as Map<String, dynamic>;
        final de = d['challenger'] as Map<String, dynamic>?;
        final vers = d['destUser'] as Map<String, dynamic>?;
        final sortant = d['direction'] == 'out' ||
            (de != null && '${de['name']}'.toLowerCase() == (pseudo ?? '').toLowerCase());
        if (sortant || (vers == null && d['direction'] != 'in')) return;
        if ((d['variant'] as Map<String, dynamic>?)?['key'] != 'standard') return;
        final temps = d['timeControl'] as Map<String, dynamic>?;
        final id = '${d['id']}';
        defis.removeWhere((x) => x.id == id);
        defis.add(DefiRecu(id, '${de?['name'] ?? '?'}', (de?['rating'] as num?)?.toInt(),
            '${temps?['show'] ?? ''}', d['rated'] == true, temps?['type'] == 'clock'));
        notifyListeners();
      case 'challengeCanceled' || 'challengeDeclined':
        final id = '${(e['challenge'] as Map<String, dynamic>)['id']}';
        defis.removeWhere((x) => x.id == id);
        notifyListeners();
    }
  }

  // ---------- Chercher ou défier ----------

  Future<bool> _pret() async {
    message = null;
    final refus = !connecte
        ? 'Se connecter d\'abord au compte Lichess'
        : partieEnCours
            ? 'Une partie est déjà en cours'
            : empechement();
    if (refus != null) {
      message = refus;
      notifyListeners();
      return false;
    }
    try {
      await preparer?.call();
    } catch (e) {
      message = '$e'.replaceFirst('Bad state: ', '');
      notifyListeners();
      return false;
    }
    _arreterAttente();
    await ouvrirSalon();
    if (_salon == null) return false; // le message dit pourquoi
    return true;
  }

  Future<void> _essayer(Future<void> Function() f) async {
    try {
      await f();
    } on ErreurLichess catch (e) {
      message = e.message;
    }
    notifyListeners();
  }

  /// Adversaire au hasard, partie amicale.
  Future<void> chercher(int minutes, int increment) async {
    if (!await _pret()) return;
    attente = 'Recherche d\'un adversaire…';
    notifyListeners();
    await _essayer(() async {
      try {
        final flux = await api.chercher(minutes: minutes, increment: increment);
        _suivreAttente(flux, fin: 'Recherche arrêtée par Lichess, relancer si besoin');
      } on ErreurLichess {
        attente = null;
        rethrow;
      }
    });
  }

  Future<void> defier(String joueur, int minutes, int increment, {String couleur = 'random'}) async {
    final nom = joueur.trim();
    if (nom.isEmpty) return;
    if (!await _pret()) return;
    attente = 'En attente de $nom…';
    notifyListeners();
    await _essayer(() async {
      try {
        final flux = await api.defier(nom, secondes: minutes * 60, increment: increment, couleur: couleur);
        _suivreAttente(flux, fin: '$nom n\'a pas répondu', joueur: nom);
      } on ErreurLichess catch (e) {
        attente = null;
        if (e.code == 404) throw ErreurLichess('Joueur introuvable : $nom', 404);
        rethrow;
      }
    });
  }

  void _suivreAttente(FluxLichess flux, {required String fin, String? joueur}) {
    if (attente == null) {
      flux.fermer(); // annulée entre-temps
      return;
    }
    _fluxAttente = flux;
    String? issue;
    flux.evenements.listen((e) {
      issue = e['done'] as String? ?? issue;
    }, onDone: () {
      if (_fluxAttente != flux) return;
      _fluxAttente = null;
      if (issue == 'declined') {
        attente = null;
        message = '$joueur a refusé le défi';
        notifyListeners();
        return;
      }
      // La partie est annoncée par le salon, parfois juste après la fermeture.
      Timer(delaiReprise * 2, () {
        if (_ferme || _fluxAttente != null || partieEnCours || attente == null) return;
        attente = null;
        message = fin;
        notifyListeners();
      });
    });
  }

  Future<void> defierOrdinateur(int niveau, int minutes, int increment, {String couleur = 'random'}) async {
    if (!await _pret()) return;
    attente = 'Création de la partie…';
    notifyListeners();
    await _essayer(() async {
      try {
        await api.defierOrdinateur(niveau: niveau, secondes: minutes * 60, increment: increment, couleur: couleur);
      } on ErreurLichess {
        attente = null;
        rethrow;
      }
    });
  }

  Future<void> accepter(DefiRecu defi) async {
    if (defi.classee) {
      message = 'Partie classée : seules les parties amicales sont acceptées pour l\'instant';
      notifyListeners();
      return;
    }
    if (!await _pret()) return;
    await _essayer(() async {
      await api.accepterDefi(defi.id);
      defis.removeWhere((x) => x.id == defi.id);
    });
  }

  Future<void> refuser(DefiRecu defi) => _essayer(() async {
        defis.removeWhere((x) => x.id == defi.id);
        await api.refuserDefi(defi.id);
      });

  void annulerAttente() {
    _arreterAttente();
    notifyListeners();
  }

  void _arreterAttente() {
    final f = _fluxAttente;
    _fluxAttente = null;
    attente = null;
    f?.fermer(); // fermer le flux retire la recherche ou le défi
  }

  // ---------- Partie ----------

  /// Affiche sur l'échiquier la partie restée en cours sur Lichess.
  Future<void> reprendre() async {
    final g = aReprendre;
    if (g == null) return;
    message = null;
    final refus = empechement();
    if (refus != null) {
      message = refus;
      notifyListeners();
      return;
    }
    try {
      await preparer?.call();
    } catch (e) {
      message = '$e'.replaceFirst('Bad state: ', '');
      notifyListeners();
      return;
    }
    await ouvrirSalon();
    if (partie?.id != '${g['gameId']}') _rejoindre(g);
  }

  void _rejoindre(Map<String, dynamic> g) {
    final id = '${g['gameId'] ?? g['id']}';
    final adversaire = g['opponent'] as Map<String, dynamic>?;
    _arreterAttente();
    aReprendre = null;
    message = null;
    defis.clear();
    _envoi = null;
    _envoye = -1;
    _echecRobot = null;
    _echecs = 0;
    _enregistre = null;
    final p = PartieLigne(id, g['color'] == 'white', '${adversaire?['username'] ?? '?'}');
    partie = p;
    _preparerEchiquier(p);
    _horloge?.cancel();
    _horloge = Timer.periodic(const Duration(milliseconds: 500), (_) => notifyListeners());
    surDebut?.call();
    _ouvrirPartie(p);
    notifyListeners();
  }

  void _preparerEchiquier(PartieLigne p) {
    cerveau.partieEnLigne = true; // avant tout : aucune aide de Stockfish
    cerveau.arreterPartie();
    cerveau.enPause = false;
    cerveau.mode = ModeJeu.enLigne;
    cerveau.moteurAvecLesNoirs = p.jeSuisBlanc;
    cerveau.coupMainAdmis = _admettre;
    var repris = false;
    try {
      if (fichierPartie.existsSync()) {
        final j = jsonDecode(fichierPartie.readAsStringSync()) as Map<String, dynamic>;
        if (j['id'] == p.id) {
          repris = cerveau.reprendre([for (final c in j['coups'] as List<dynamic>) '$c'],
              [for (final z in j['zones'] as List<dynamic>) z as String?]);
        }
      }
    } catch (e) {
      cerveau.journal.erreur('Partie en ligne enregistrée illisible : $e');
    }
    if (!repris) cerveau.nouvellePartie();
    if (cerveau.liaison.etat == EtatLiaison.connecte) {
      cerveau.liaison.envoyer('CASES?').catchError((Object _) {});
    }
    cerveau.lancerPartie();
  }

  /// Coups lus à la main : les nôtres, ou celui que l'adversaire vient de jouer.
  bool _admettre(CoupLegal c) {
    final p = partie;
    if (p == null) return true;
    if (!p.recue) return false;
    final i = cerveau.coups.length;
    if (i < p.san.length) return c.san == p.san[i];
    return p.enCours && i == p.san.length && cerveau.traitAuxBlancs == p.jeSuisBlanc;
  }

  Future<void> _ouvrirPartie(PartieLigne p) async {
    _reprise?.cancel();
    if (_ferme || partie != p || !p.enCours) return;
    try {
      final flux = await api.partie(p.id);
      if (_ferme || partie != p) {
        flux.fermer();
        return;
      }
      _fluxPartie?.fermer();
      _fluxPartie = flux;
      flux.evenements.listen((e) => _surPartie(p, e), onDone: () {
        if (_fluxPartie != flux) return;
        _fluxPartie = null;
        _reessayerPartie(p);
      });
    } on ErreurLichess catch (e) {
      message = e.message;
      notifyListeners();
      if (e.code == 404) {
        p.statut = 'unknownFinish';
        _planifier();
      } else {
        _reessayerPartie(p);
      }
    }
  }

  void _reessayerPartie(PartieLigne p) {
    if (_ferme || partie != p || !p.enCours) return;
    _echecs++;
    _reprise?.cancel();
    _reprise = Timer(delaiReprise * math.min(_echecs, 5), () => _ouvrirPartie(p));
  }

  void _surPartie(PartieLigne p, Map<String, dynamic> e) {
    if (partie != p) return;
    switch (e['type']) {
      case 'gameFull':
        final lui = (p.jeSuisBlanc ? e['black'] : e['white']) as Map<String, dynamic>?;
        if (lui != null) {
          p.adversaire = lui['aiLevel'] != null
              ? 'Ordinateur niveau ${lui['aiLevel']}'
              : '${lui['name'] ?? p.adversaire}${lui['rating'] != null ? ' (${lui['rating']})' : ''}';
        }
        p.classee = e['rated'] == true;
        p.recue = true;
        _echecs = 0;
        _etat(p, e['state'] as Map<String, dynamic>);
      case 'gameState':
        _etat(p, e);
      case 'opponentGone':
        if (e['gone'] == true) {
          p.victoireDansS = (e['claimWinInSeconds'] as num?)?.toInt();
          p._partiLe = DateTime.now();
        } else {
          p.victoireDansS = null;
          p._partiLe = null;
        }
        notifyListeners();
    }
  }

  void _etat(PartieLigne p, Map<String, dynamic> s) {
    final coups = '${s['moves'] ?? ''}'.split(' ').where((c) => c.isNotEmpty).toList();
    final (uci, san) = _rejouer(coups);
    if (san.length != coups.length) {
      message = 'Coup de Lichess non compris : ${coups[san.length]}';
      cerveau.journal.erreur(message!);
    }
    p.uci = uci;
    p.san = san;
    p.blancsMs = (s['wtime'] as num?)?.toInt() ?? p.blancsMs;
    p.noirsMs = (s['btime'] as num?)?.toInt() ?? p.noirsMs;
    p.recuLe = DateTime.now();
    p.statut = '${s['status'] ?? p.statut}';
    p.vainqueur = s['winner'] as String?;
    final nulleLui = s[p.jeSuisBlanc ? 'bdraw' : 'wdraw'] == true;
    p.nulleProposeeParAdversaire = nulleLui;
    p.nulleProposeeParMoi = s[p.jeSuisBlanc ? 'wdraw' : 'bdraw'] == true;
    if (s[p.jeSuisBlanc ? 'btakeback' : 'wtakeback'] == true) {
      message = 'Reprise de coup demandée par l\'adversaire : refusée';
      api.reprise(p.id, false).catchError((Object _) {});
    }
    if (!p.enCours) _finir(p);
    notifyListeners();
    _planifier();
  }

  /// Coups UCI de Lichess → (UCI normalisé, notation de la feuille).
  static (List<String>, List<String>) _rejouer(List<String> coups) {
    final partie = ch.Chess();
    final uci = <String>[], san = <String>[];
    for (var c in coups) {
      // Roque noté « roi sur sa tour » (e1h1) par certaines parties.
      const roques = {'e1h1': 'e1g1', 'e1a1': 'e1c1', 'e8h8': 'e8g8', 'e8a8': 'e8c8'};
      final roque = roques[c];
      if (roque != null && partie.get(c.substring(0, 2))?.type == ch.PieceType.KING) c = roque;
      final avant = partie.history.length;
      final ok = partie.move({
        'from': c.substring(0, 2),
        'to': c.substring(2, 4),
        if (c.length > 4) 'promotion': c.substring(4, 5),
      });
      if (!ok || partie.history.length == avant) break;
      uci.add(c);
      final dernier = partie.undo_move()!;
      san.add(partie.move_to_san(dernier));
      partie.make_move(dernier);
    }
    return (uci, san);
  }

  /// Le coup [i] de la partie affichée, au format UCI.
  String? _uciLocal(int i) {
    final partie = ch.Chess();
    for (var k = 0; k <= i; k++) {
      if (!partie.move(cerveau.coups[k])) return null;
    }
    final m = partie.history.last.move;
    return '${m.fromAlgebraic}${m.toAlgebraic}${m.promotion?.name ?? ''}';
  }

  void _finir(PartieLigne p) {
    _finies.add(p.id);
    _fluxPartie?.fermer();
    _fluxPartie = null;
    _reprise?.cancel();
    _horloge?.cancel();
    _envoiPlusTard?.cancel();
    p.victoireDansS = null;
    p.nulleProposeeParAdversaire = false;
    cerveau.partieEnLigne = false;
    cerveau.journal.info('Partie Lichess terminée : ${p.texteFin}');
    _oublierPartie();
    if (!_ecran) _fermerSalon();
  }

  // ---------- Accord entre Lichess et l'échiquier ----------

  void _surCerveau() {
    _enregistrer();
    _planifier();
  }

  void _planifier() {
    if (_planifie || _ferme) return;
    _planifie = true;
    scheduleMicrotask(() {
      _planifie = false;
      if (!_ferme) _avancer();
    });
  }

  bool get _affichee => cerveau.mode == ModeJeu.enLigne && cerveau.partieLancee;

  void _avancer() {
    final p = partie;
    if (p == null || !p.recue || !_affichee || cerveau.fin != null) return;
    final ici = cerveau.coups, la = p.san;
    final occupe = _robotOccupe || cerveau.executeur.enCours;
    final commun = math.min(ici.length, la.length);
    for (var i = 0; i < commun; i++) {
      if (ici[i] != la[i]) {
        if (!occupe) _reconstruire(p);
        return;
      }
    }
    if (ici.length > la.length) {
      // Coup joué ici, pas encore connu de Lichess : envoyé même si le robot est encore en route.
      final i = la.length;
      if (p.enCours && ici.length == i + 1 && i.isEven == p.jeSuisBlanc) {
        _envoyer(p, i);
      } else if (!occupe) {
        _revenir(i);
      }
      return;
    }
    if (occupe) return;
    if (ici.length < la.length) {
      final i = ici.length;
      // Le robot ne bouge que sur un plateau conforme, quand personne n'est en train de jouer.
      if (_echecRobot == i ||
          !robotPret() ||
          cerveau.enPause ||
          cerveau.enConfirmation ||
          cerveau.miseEnPlaceAFaire ||
          cerveau.casesEnEcart.isNotEmpty ||
          cerveau.arriveeNonDetectee.isNotEmpty) {
        return;
      }
      _robotJoue(p, i);
      return;
    }
    if (!p.enCours) cerveau.terminerPartie(FinPartie(p.texteFin, p.vainqueurBlanc));
  }

  Future<void> _robotJoue(PartieLigne p, int i) async {
    _robotOccupe = true;
    final adverse = i.isEven != p.jeSuisBlanc;
    try {
      // Plusieurs coups de retard (reprise) : seul le dernier est annoncé.
      await cerveau.jouer(p.uci[i], executer: true, annoncer: adverse && i == p.uci.length - 1);
    } catch (e) {
      if (cerveau.coups.length == i) {
        _echecRobot = i;
        message = '$e'.replaceFirst('Bad state: ', '');
      }
      cerveau.journal.erreur('Coup de l\'adversaire sur l\'échiquier : $e');
    } finally {
      _robotOccupe = false;
      notifyListeners();
      _planifier();
    }
  }

  /// Après un blocage (zones d'attente pleines…), le robot peut réessayer.
  void reessayer() {
    _echecRobot = null;
    message = null;
    notifyListeners();
    _planifier();
  }

  bool get robotBloque => _echecRobot != null && _echecRobot == cerveau.coups.length;

  Future<void> _envoyer(PartieLigne p, int i) async {
    if (_envoi != null || _envoye == i || (_envoiPlusTard?.isActive ?? false)) return;
    final uci = _uciLocal(i);
    if (uci == null) return _reconstruire(p);
    _envoi = i;
    try {
      await api.jouer(p.id, uci);
      _envoye = i;
      if (message != null && message!.startsWith('Lichess')) message = null;
    } on ErreurLichess catch (e) {
      cerveau.journal.erreur('Coup $uci non transmis : ${e.message}');
      if (e.passagere) {
        message = 'Lichess injoignable : le coup sera renvoyé';
        _envoiPlusTard = Timer(delaiReprise, _planifier);
      } else {
        // Laisse arriver l'état de la partie (coup déjà reçu, partie finie…) avant de revenir en arrière.
        await Future<void>.delayed(delaiReprise);
        if (partie == p && p.enCours && p.san.length == i && cerveau.coups.length > i) {
          message = 'Coup refusé par Lichess : replacer les pièces';
          _revenir(i);
          _fluxPartie?.fermer();
          _fluxPartie = null;
          _reessayerPartie(p);
        }
      }
    } finally {
      _envoi = null;
      notifyListeners();
      _planifier();
    }
  }

  void _revenir(int n) {
    _envoye = -1;
    while (cerveau.coups.length > n) {
      if (!cerveau.annulerCoup()) return;
    }
    notifyListeners();
  }

  /// L'échiquier ne raconte plus la même partie que Lichess : on repart de celle de Lichess.
  void _reconstruire(PartieLigne p) {
    _envoye = -1;
    message = 'Plateau remis à la position de Lichess : replacer les pièces';
    cerveau.journal.erreur(message!);
    cerveau.reprendre(p.san, List<String?>.of(cerveau.rangement));
    notifyListeners();
  }

  // ---------- Actions du joueur ----------

  /// Abandon, ou annulation tant que les deux joueurs n'ont pas joué.
  bool get annulable => (partie?.uci.length ?? 0) < 2;

  Future<void> abandonner() => _essayer(() async {
        final p = partie;
        if (p == null || !p.enCours) return;
        annulable ? await api.annuler(p.id) : await api.abandonner(p.id);
      });

  /// Propose la nulle, ou accepte celle de l'adversaire.
  Future<void> nulle(bool oui) => _essayer(() async {
        final p = partie;
        if (p == null || !p.enCours) return;
        final reponse = p.nulleProposeeParAdversaire;
        await api.nulle(p.id, oui);
        if (oui && !reponse) message = 'Nulle proposée';
        if (!oui) p.nulleProposeeParAdversaire = false;
      });

  Future<void> reclamerVictoire() => _essayer(() async {
        final p = partie;
        if (p != null && p.enCours) await api.reclamerVictoire(p.id);
      });

  /// Range la partie terminée.
  void fermerPartie() {
    final p = partie;
    if (p == null || p.enCours) return;
    partie = null;
    message = null;
    surFermeture?.call();
    cerveau.coupMainAdmis = null;
    cerveau.arreterPartie();
    cerveau.mode = ModeJeu.deuxJoueurs;
    notifyListeners();
  }

  // ---------- Enregistrement ----------

  void _enregistrer() {
    final p = partie;
    if (p == null || !p.enCours || !_affichee) return;
    final texte = jsonEncode({'id': p.id, 'coups': cerveau.coups, 'zones': cerveau.rangement});
    if (texte == _enregistre) return;
    _enregistre = texte;
    try {
      fichierPartie.parent.createSync(recursive: true);
      fichierPartie.writeAsStringSync(texte);
    } catch (e) {
      debugPrint('Partie en ligne non enregistrée : $e');
    }
  }

  void _oublierPartie() {
    _enregistre = null;
    if (fichierPartie.existsSync()) fichierPartie.deleteSync();
  }

  @override
  void notifyListeners() {
    if (!_ferme) super.notifyListeners();
  }

  @override
  void dispose() {
    _ferme = true;
    cerveau.removeListener(_surCerveau);
    cerveau.liaison.removeListener(_planifier);
    cerveau.executeur.removeListener(_planifier);
    _horloge?.cancel();
    _reprise?.cancel();
    _repriseSalon?.cancel();
    _envoiPlusTard?.cancel();
    annulerConnexion();
    _arreterAttente();
    _salon?.fermer();
    _fluxPartie?.fermer();
    super.dispose();
  }
}
