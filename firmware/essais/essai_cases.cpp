// Essai sur ordinateur du bloc MATRICE du firmware : fausses fonctions Arduino + matrice de reeds et de diodes simulée.
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <set>
#include <string>
#include <vector>
#include "defs_broches.h"

#define String std::string
enum { LOW = 0, HIGH = 1, INPUT = 1, INPUT_PULLUP = 2, OUTPUT_OPEN_DRAIN = 3 };

static int mode[40];
static bool rowLow[8];
static bool piece[64];
static unsigned long t_ms = 1000;
static int maxLows = 0;
static std::vector<std::string> evenements;

static int rangeeDe(int pin);
static int colonneDe(int pin);
static void digitalWrite(int pin, int v);
static int digitalRead(int pin);

static void pinMode(int pin, int m) { mode[pin] = m; }
static void delayMicroseconds(unsigned) {}
static unsigned long millis() { return t_ms; }
static void dire(const std::string &l) { evenements.push_back(l); }

#include "matrice.inc"

static int rangeeDe(int pin) { for (int r = 0; r < 8; r++) if (BROCHES_RANGEES[r] == pin) return r; return -1; }
static int colonneDe(int pin) { for (int c = 0; c < 8; c++) if (BROCHES_COLONNES[c] == pin) return c; return -1; }

static void digitalWrite(int pin, int v) {
  int r = rangeeDe(pin);
  if (r < 0 || mode[pin] != OUTPUT_OPEN_DRAIN) { printf("  écriture inattendue sur la broche %d\n", pin); exit(2); }
  rowLow[r] = (v == LOW);
  int n = 0; for (int i = 0; i < 8; i++) n += rowLow[i];
  if (n > maxLows) maxLows = n;
}
// colonne tirée au 3,3 V ; ampoule fermée + diode (colonne → rangée) : lue à 0 si la rangée choisie est à 0
static int digitalRead(int pin) {
  int c = colonneDe(pin);
  if (c < 0) { printf("  lecture inattendue sur la broche %d\n", pin); exit(2); }
  for (int r = 0; r < 8; r++) if (rowLow[r] && piece[r * 8 + c]) return LOW;
  return HIGH;
}

// référence indépendante : même algorithme que Geometrie.versHex (simulateur.dart)
static std::string versHexRef(const bool *cases) {
  std::string b;
  for (int quartet = 15; quartet >= 0; quartet--) {
    int v = 0;
    for (int k = 3; k >= 0; k--) v = (v << 1) | (cases[quartet * 4 + k] ? 1 : 0);
    b += "0123456789ABCDEF"[v];
  }
  return b;
}

static int ok = 0, ko = 0;
static void verif(bool c, const char *txt) { if (c) ok++; else { ko++; printf("  [ÉCHEC] %s\n", txt); } }
static void effacer() { memset(piece, 0, sizeof piece); }
static void ticks(int n) { for (int i = 0; i < n; i++) { t_ms += 50; casesSurveiller(); } }

int main() {
  printf("A. Brochage\n");
  std::set<int> toutes;
  int liste[] = {BROCHE_STEP_A, BROCHE_STEP_B, BROCHE_DIR_A, BROCHE_DIR_B, BROCHE_FDC_X, BROCHE_FDC_Y, BROCHE_MAG, BROCHE_LED};
  for (int p : liste) toutes.insert(p);
  for (int p : BROCHES_RANGEES) toutes.insert(p);
  for (int p : BROCHES_COLONNES) toutes.insert(p);
  verif(toutes.size() == 24, "24 signaux sur 24 broches distinctes");
  verif(BROCHE_STEP_A == 23 && BROCHE_STEP_B == 22 && BROCHE_DIR_A == 13 && BROCHE_DIR_B == 15, "STEP A 23, STEP B 22, DIR A 13, DIR B 15");
  verif(BROCHE_FDC_X == 27 && BROCHE_FDC_Y == 14, "X− 27, Y− 14");
  int r_att[8] = {21, 19, 18, 5, 17, 16, 4, 2}, c_att[8] = {26, 25, 33, 32, 35, 34, 39, 36};
  bool egal = true; for (int i = 0; i < 8; i++) egal = egal && BROCHES_RANGEES[i] == r_att[i] && BROCHES_COLONNES[i] == c_att[i];
  verif(egal, "rangées 21 19 18 5 17 16 4 2 ; colonnes a à h = 26 25 33 32 35 34 39 36");
  bool reg = true; for (int p : {BROCHE_STEP_A, BROCHE_STEP_B, BROCHE_DIR_A, BROCHE_DIR_B, BROCHE_FDC_X, BROCHE_FDC_Y}) reg = reg && p < 32;
  verif(reg, "broches du shield < 32 (registres GPIO_OUT / GPIO_IN)");
  bool sortieOk = true; for (int p : BROCHES_RANGEES) sortieOk = sortieOk && !(p == 34 || p == 35 || p == 36 || p == 39);
  for (int p : {BROCHE_STEP_A, BROCHE_STEP_B, BROCHE_DIR_A, BROCHE_DIR_B}) sortieOk = sortieOk && !(p == 34 || p == 35 || p == 36 || p == 39);
  verif(sortieOk, "aucune sortie sur une broche d'entrée seule (34, 35, 36, 39)");
  verif(!toutes.count(6) && !toutes.count(7) && !toutes.count(8) && !toutes.count(9) && !toutes.count(10) && !toutes.count(11), "aucune broche de la mémoire flash (6 à 11)");

  printf("B. Lecture de la matrice\n");
  casesInit();
  verif(mode[21] == OUTPUT_OPEN_DRAIN && mode[2] == OUTPUT_OPEN_DRAIN, "rangées en drain ouvert");
  verif(mode[36] == INPUT && mode[35] == INPUT && mode[32] == INPUT_PULLUP && mode[26] == INPUT_PULLUP, "colonnes e à h (35 34 39 36) sans tirage interne, a à d (26 25 33 32) avec");
  bool hautes = true; for (int r = 0; r < 8; r++) hautes = hautes && !rowLow[r];
  verif(hautes, "rangées relâchées après l'initialisation");
  verif(casesHex(casesLire()) == "0000000000000000", "plateau vide : 0000000000000000");
  effacer(); piece[1 * 8 + 4] = true;   // e2 = rangée 2 (indice 1), colonne e (indice 4)
  verif(casesHex(casesLire()) == "0000000000001000", "e2 seule : 0000000000001000");
  effacer(); for (int c = 0; c < 8; c++) for (int r : {0, 1, 6, 7}) piece[r * 8 + c] = true;
  verif(casesHex(casesLire()) == "FFFF00000000FFFF", "position de départ : FFFF00000000FFFF");
  effacer(); for (int i = 0; i < 64; i++) piece[i] = true;
  verif(casesHex(casesLire()) == "FFFFFFFFFFFFFFFF", "64 cases : FFFFFFFFFFFFFFFF");
  srand(7); int faux = 0;
  for (int essai = 0; essai < 3000; essai++) {
    effacer(); int n = rand() % 33; for (int k = 0; k < n; k++) piece[rand() % 64] = true;
    if (casesHex(casesLire()) != versHexRef(piece)) faux++;
  }
  verif(faux == 0, "3000 positions au hasard = codage de l'appli (versHex)");
  verif(maxLows == 1, "une seule rangée à 0 à la fois");
  hautes = true; for (int r = 0; r < 8; r++) hautes = hautes && !rowLow[r];
  verif(hautes, "rangées relâchées après chaque lecture");

  printf("C. Anti-rebond et messages\n");
  effacer(); casesInit(); evenements.clear(); t_ms = 1000;
  piece[12] = true; ticks(1); piece[12] = false; ticks(3);
  verif(evenements.empty(), "un parasite d'une lecture : aucun message");
  piece[12] = true; ticks(2);
  verif(evenements.empty(), "2 lectures identiques : pas encore de message");
  ticks(1);
  verif(evenements.size() == 1 && evenements[0] == "CASES 0000000000001000", "3 lectures : un message CASES 0000000000001000");
  ticks(10);
  verif(evenements.size() == 1, "état inchangé : pas de nouveau message");
  piece[12] = false; piece[28] = true; ticks(2); piece[12] = false; piece[28] = false; piece[20] = true; ticks(3);
  verif(evenements.size() == 2 && evenements[1] == "CASES 0000000000100000", "changement en cours de filtrage : seul l'état final est annoncé");
  verif(casesHex(casesStables) == "0000000000100000", "CASES? répond l'état stable");
  unsigned long avant = t_ms; casesSurveiller();
  verif(t_ms == avant && evenements.size() == 2, "pas de lecture avant 50 ms");

  printf("\n%d vérification(s), %d échec(s)\n", ok + ko, ko);
  return ko ? 1 : 0;
}
