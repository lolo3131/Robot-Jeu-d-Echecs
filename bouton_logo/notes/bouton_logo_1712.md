# Bouton tournant « logo » : marche / arrêt (17/12/2026)

## Version en cours : 2 pièces imprimées, démontables
**Décision** : pas de lamelles de plaquage, le frottement de l'axe dans son logement suffit ; tout doit être démontable.
**Ajout** : l'axe dépasse de 6 mm sous le rotor pour pouvoir y poser un point de colle chaude au cas où. Il faut ≈ 18 mm libres sous le bois (au lieu de 10).
**Demande** : logo = interrupteur au quart de tour ; arrêt menton vers le joueur, marche menton vers l'échiquier (antihoraire vu de dessus) ; axe caché entre les yeux ; deux pièces ; ressort à lamelles qui plaque le logo ; robustesse ; colle chaude pour fixer. Axe tout imprimé (choix de l’auteur, risque de casse signalé).
**Logo** : fichier de l’auteur `logo_final.stl` (32 × 47,8 × 2) réduit à **34 mm de haut** → 22,8 de large. **Pivot sur le nez** (idée de l’auteur) : 6,7 sous les yeux, environ 1,65 vers la partie noire. **Axe Ø 4,5, perçage 5** (choix de l’auteur ; remplace Ø 4 / 4,5) : 1 mm de matière autour du trou. Le logo se décale d'environ 13 mm entre arrêt et marche et balaie un rayon de 26 mm.
**Statut** : fichiers livrés, rien d'imprimé ni d'essayé.
**Vue 3D** (privée) : https://claude.ai/artifact/NG8MetnoBtZjTHkfYosVW5

Générateur : `claude/bouton_v3.py` (utilise `claude/bouton_bascule.py`, `claude/bouton_logo.py` et `logo/logo_final.stl`). Sur le Mac : `~/Jeux d'echec/mecanique/bouton_logo_2pieces/` (`plateau_34mm_A1mini.3mf`). Les dossiers `bouton_logo/` et `bouton_logo_bascule/` sont périmés.

- Pièce 1 : logo + axe (imprimé logo à plat, axe vers le haut).
- Pièce 2 : rotor (fourreau fendu en 2 qui serre l'axe en D, 2 pions en fourche, 2 bras de butée contre le canon de l'inverseur). Aucune colle, se retire en tirant.
- Inverseur MTS-102 sans écrous, collé à chaud sous le bois (se décolle) ; pas de platine.

**Montage** : perçage Ø 5 ; logo en arrêt ; rotor par dessous, poussé jusqu'à toucher le bois ; inverseur vers le bord gauche, face métal du boîtier à 25 mm du centre de l'axe, levier penché à l'opposé du joueur entre les 2 pions, centré entre les butées, puis collé. ≈ 18 mm libres sous le bois, 40 mm libres vers la gauche.

**Contrôles (calcul)** : 27/27 cas de tolérance basculent dans les deux sens ; interférences nulles ; butées à 0° et 90°. Le serrage du rotor dépend de l'imprimante : à vérifier à l'essai. Couple admissible de l'axe Ø 4,5 estimé ≈ 35 N·cm : ne pas forcer en butée ; levier de l'inverseur entre 17,5 et 20,5 mm ; PETG, 100 % de remplissage, imprimer un logo de rechange.

## Versions abandonnées
Version à lamelles et colle sur le rotor.
Micro-rupteur + MOSFET (`claude/bouton_logo.py`), puis platine + came + inverseur (`claude/bouton_bascule.py`).
