import '../atelier/cerveau.dart';
import 'controleur.dart';

/// Imite la main du joueur sur l'échiquier simulé : la pièce prise est retirée d'abord.
void jouerSurSimule(Controleur c, CoupLegal coup) {
  final avant = Cerveau.plateau(c.cerveau.fen), apres = Cerveau.plateau(coup.fenApres);
  final sim = c.simulateur;
  final changees = {...avant.keys, ...apres.keys}.where((s) => avant[s] != apres[s]).toList();
  for (final s in changees.where(avant.containsKey)) {
    sim.retirer(s);
  }
  // Les capteurs doivent voir la case d'arrivée vide avant d'y voir la nouvelle pièce.
  Future<void>.delayed(const Duration(milliseconds: 120), () {
    for (final s in changees.where(apres.containsKey)) {
      sim.poser(apres[s]!, s);
    }
  });
}
