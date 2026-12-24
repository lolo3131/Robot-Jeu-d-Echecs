// Essai sur ordinateur du bloc MOUVEMENT du firmware (echecs_esp32.ino, entre « DEBUT MOUVEMENT » et « FIN MOUVEMENT »).
// Le code du firmware est inclus tel quel (extrait par lancer.sh) ; seuls le matériel (GPIO, minuterie, Bluetooth)
// est simulé. L'interruption tic() est appelée toutes les 25 µs simulées, la boucle principale (suiteMove)
// toutes les `periode` ms, et on relève chaque front montant de STEP : la trajectoire est reconstruite à partir
// de ces pas, sans se fier aux compteurs du firmware.
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cmath>
#include <string>
#include <vector>
#include <fstream>
#include <sstream>
#include <functional>
#include <algorithm>

#define IRAM_ATTR
#define HIGH 1
#define LOW 0
static const uint32_t GPIO_OUT_W1TS_REG = 1, GPIO_OUT_W1TC_REG = 2, GPIO_IN_REG = 3;

struct String {
  std::string s;
  String() {}
  String(const char *c) : s(c) {}
  String(float f, int d) { char b[64]; snprintf(b, sizeof b, "%.*f", d, f); s = b; }
  String operator+(const String &o) const { String r; r.s = s + o.s; return r; }
  String operator+(const char *c) const { String r; r.s = s + c; return r; }
};
struct portMUX_TYPE { int x; };
#define portMUX_INITIALIZER_UNLOCKED {0}
#define portENTER_CRITICAL(m) ((void)0)
#define portEXIT_CRITICAL(m) ((void)0)
struct hw_timer_t {};

#include "defs_broches.h"
#include "defs_constantes.h"

// ---- matériel simulé
static uint32_t gpio_out = 0, gpio_in = 0xFFFFFFFFu;
static long tics = 0;  // temps simulé en tics de 25 µs
struct Front { long t; int moteur; int dir; };
static std::vector<Front> fronts;
struct ChgDir { long t; int moteur; int val; };
static std::vector<ChgDir> chgDir;
static std::vector<std::pair<double, std::string>> lignes;  // (ms, texte) émis par dire()

static void reg_write(uint32_t reg, uint32_t v) {
  uint32_t avant = gpio_out;
  if (reg == GPIO_OUT_W1TS_REG) gpio_out |= v;
  else if (reg == GPIO_OUT_W1TC_REG) gpio_out &= ~v;
  uint32_t montes = gpio_out & ~avant;
  uint32_t change = gpio_out ^ avant;
  int dirA = (gpio_out >> BROCHE_DIR_A) & 1, dirB = (gpio_out >> BROCHE_DIR_B) & 1;
  if (montes & (1u << BROCHE_STEP_A)) fronts.push_back({tics, 0, dirA ? 1 : -1});
  if (montes & (1u << BROCHE_STEP_B)) fronts.push_back({tics, 1, dirB ? 1 : -1});
  if (change & (1u << BROCHE_DIR_A)) chgDir.push_back({tics, 0, dirA});
  if (change & (1u << BROCHE_DIR_B)) chgDir.push_back({tics, 1, dirB});
}
static uint32_t reg_read(uint32_t reg) { return reg == GPIO_IN_REG ? gpio_in : 0; }
#define REG_WRITE(r, v) reg_write((r), (v))
#define REG_READ(r) reg_read((r))
static void digitalWrite(int broche, int val) { reg_write(val ? GPIO_OUT_W1TS_REG : GPIO_OUT_W1TC_REG, 1u << broche); }
static void delayMicroseconds(int) {}
static unsigned long millis() { return (unsigned long)(tics * 25 / 1000); }

static float origX = 24.25f, origY = -25.0f;
static float limXmin = 25.0f, limXmax = 375.0f, limYmin = -25.0f, limYmax = 425.0f;
static portMUX_TYPE verrou = portMUX_INITIALIZER_UNLOCKED;
static void dire(const String &l) { lignes.push_back({tics * 0.025, l.s}); }

#include "mouvement.inc"

enum EtatHome { H_RIEN, H_DEGAGE_X, H_RANGE };
static EtatHome etatHome = H_RIEN;
#include "arreter.inc"

// ---- outils d'essai
static double pas_par_mm() { return PAS_PAR_MM; }
struct Pt { double t, x, y; };
static std::vector<Pt> trace;  // position après chaque front de STEP
static void construire_trace(double x0, double y0) {
  trace.clear();
  long a = 0, b = 0;
  trace.push_back({0, x0, y0});
  for (auto &f : fronts) {
    if (f.moteur == 0) a += f.dir; else b += f.dir;
    trace.push_back({f.t * 0.025e-3, x0 + (a + b) / (2.0 * PAS_PAR_MM), y0 + (b - a) / (2.0 * PAS_PAR_MM)});
  }
}
static Pt pos_a(double t) {
  auto it = std::upper_bound(trace.begin(), trace.end(), t, [](double v, const Pt &p) { return v < p.t; });
  if (it == trace.begin()) return trace.front();
  return *(it - 1);
}
static double vitesse_a(double t, double fen = 0.03) {
  Pt p1 = pos_a(t - fen / 2), p2 = pos_a(t + fen / 2);
  return std::hypot(p2.x - p1.x, p2.y - p1.y) / fen;
}

static int echecs = 0, essais = 0;
static void verifie(bool ok, const char *msg, double val = NAN) {
  essais++;
  if (!ok) echecs++;
  if (std::isnan(val)) printf("  [%s] %s\n", ok ? "OK " : "ÉCHEC", msg);
  else printf("  [%s] %s : %.3f\n", ok ? "OK " : "ÉCHEC", msg, val);
}

static void ordreMove(float x, float y, float v, float vs = 0, float a = 0) {
  // même traitement que le gestionnaire de l'ordre MOVE du firmware
  file[(fileDebut + fileNb) % 16] = Cible{x, y, v > 0 ? v : 90, vs > 0 ? vs : 0, a > 0 ? a : 0};
  fileNb++;
}
static void ordreMoveTexte(const std::string &l) {
  std::istringstream in(l);
  std::string mot; float v[5] = {0, 0, 90, 0, 0}; in >> mot; int n = 0;
  while (n < 5 && (in >> v[n])) n++;
  ordreMove(v[0], v[1], v[2], v[3], v[4]);
}

// Fait tourner le temps jusqu'à `fin_s`, la boucle principale passant toutes les `periode_ms`.
static void courir(double fin_s, double periode_ms, std::function<void(double)> evt = nullptr) {
  long fin = tics + (long)(fin_s / 25e-6);
  long periode = (long)(periode_ms * 1000 / 25);
  long prochain = tics;
  while (tics < fin) {
    if (evt) evt(tics * 25e-6);
    tic();
    if (tics >= prochain) { suiteMove(); prochain += periode; }
    tics++;
  }
}
static void courir_jusqua_repos(double max_s, double periode_ms, std::function<void(double)> evt = nullptr) {
  long fin = tics + (long)(max_s / 25e-6);
  long periode = (long)(periode_ms * 1000 / 25);
  long prochain = tics;
  long calme = 0;
  while (tics < fin) {
    if (evt) evt(tics * 25e-6);
    tic();
    if (tics >= prochain) { suiteMove(); prochain += periode; }
    tics++;
    if (!mvActif && !moveEnCours && fileNb == 0) { if (++calme > 4000) break; } else calme = 0;
  }
}
static void remise_a_zero(float x, float y) {
  // place le chariot en (x, y) sans mouvement : comme après un HOME suivi d'un déplacement
  mvActif = false; mouvementAbandonne();
  posA = lroundf(((x - origX) - (y - origY)) * PAS_PAR_MM);
  posB = lroundf(((x - origX) + (y - origY)) * PAS_PAR_MM);
  fronts.clear(); chgDir.clear(); lignes.clear(); tics = 0; gpio_in = 0xFFFFFFFFu; origineFaite = true;
}
static int compte_ok_move() { int n = 0; for (auto &l : lignes) if (l.second.rfind("OK MOVE", 0) == 0) n++; return n; }

struct Stat { double vmax = 0, amax = 0, duree = 0, xf = 0, yf = 0; };
static Stat analyser(double x0, double y0) {
  construire_trace(x0, y0);
  Stat s;
  if (trace.size() < 3) return s;
  double tfin = trace.back().t;
  s.duree = tfin; s.xf = trace.back().x; s.yf = trace.back().y;
  const double fen = 0.06;
  double tdeb = trace[1].t;
  // vitesse par fenêtres de 60 ms ; accélération = pente sur ±100 ms (le bruit de quantification des pas
  // ferait sinon lire ±50 mm/s² sur des écarts de 10 ms)
  for (double t = tdeb + fen; t < tfin - fen; t += 0.01) s.vmax = std::max(s.vmax, vitesse_a(t, fen));
  for (double t = tdeb + fen + 0.1; t < tfin - fen - 0.1; t += 0.01)
    s.amax = std::max(s.amax, std::fabs(vitesse_a(t + 0.1, fen) - vitesse_a(t - 0.1, fen)) / 0.2);
  return s;
}

static void sauve_trace(const char *nom) {
  std::ofstream f(nom);
  f << "t,x,y,v\n";
  for (double t = 0.03; t < trace.back().t - 0.03; t += 0.01) {
    Pt p = pos_a(t);
    f << t << "," << p.x << "," << p.y << "," << vitesse_a(t, 0.06) << "\n";
  }
}

int main(int argc, char **argv) {
  const char *dir = argc > 1 ? argv[1] : ".";
  printf("Constantes : %.4f pas/mm, accélération par défaut %.0f mm/s², départ %.1f mm/s, max %.0f mm/s\n",
         PAS_PAR_MM, ACCEL_MM_S2, V_DEPART_MM_S, V_MAX_MM_S);

  // ---------------------------------------------------------------- A : ancien MOVE (3 paramètres)
  printf("\nA. MOVE x y v sans vs ni a (comportement de la 0.2.6) : 150 mm en ligne droite à 60 mm/s\n");
  remise_a_zero(100, 100);
  ordreMove(250, 100, 60);
  courir_jusqua_repos(10, 5);
  {
    Stat s = analyser(100, 100);
    double duree_att = (60 - 5) / 400.0 * 2 + (150 - 2 * (60.0 * 60 - 25) / 800.0) / 60.0;
    verifie(fabs(s.xf - 250) < 0.05 && fabs(s.yf - 100) < 0.05, "arrivée exacte (mm)", s.xf);
    verifie(fabs(s.vmax - 60) < 2.0, "vitesse de pointe 60 mm/s", s.vmax);
    verifie(s.amax < 400 * 1.15, "accélération maximale ≤ 400 mm/s² (+15 %)", s.amax);
    verifie(fabs(s.duree - duree_att) < 0.05, "durée conforme au trapèze 5 → 60 → 5", s.duree);
    verifie(compte_ok_move() == 1, "un seul OK MOVE", compte_ok_move());
  }

  // ---------------------------------------------------------------- B : trajets planifiés par l'appli
  std::ifstream fc(std::string(dir) + "/cas.txt");
  std::string ligne, nom;
  struct Cas { std::string nom; double x0, y0, duree_att; std::vector<std::string> ordres; std::vector<double> jonctions; };
  std::vector<Cas> cas;
  while (std::getline(fc, ligne)) {
    if (ligne.rfind("CAS ", 0) == 0) {
      Cas c; std::istringstream in(ligne.substr(4)); in >> c.nom >> c.x0 >> c.y0 >> c.duree_att; cas.push_back(c);
    } else if (ligne.rfind("JONCTION ", 0) == 0) {
      cas.back().jonctions.push_back(atof(ligne.c_str() + 9));
    } else if (ligne.rfind("MOVE ", 0) == 0) {
      cas.back().ordres.push_back(ligne);
    }
  }
  for (auto &c : cas) {
    for (double periode : {2.0, 20.0}) {
      printf("\nB. %s (boucle principale toutes les %.0f ms), %zu segment(s)\n", c.nom.c_str(), periode, c.ordres.size());
      remise_a_zero(c.x0, c.y0);
      // les ordres arrivent par le Bluetooth : un toutes les 4 ms
      size_t envoyes = 0;
      courir_jusqua_repos(c.duree_att * 2 + 5, periode, [&](double t) {
        while (envoyes < c.ordres.size() && t >= 0.010 + envoyes * 0.004) ordreMoveTexte(c.ordres[envoyes++]);
      });
      Stat s = analyser(c.x0, c.y0);
      std::istringstream last(c.ordres.back()); std::string m; double lx, ly; last >> m >> lx >> ly;
      verifie(fabs(s.xf - lx) < 0.05 && fabs(s.yf - ly) < 0.05, "arrivée exacte", hypot(s.xf - lx, s.yf - ly));
      verifie(compte_ok_move() == (int)c.ordres.size(), "un OK MOVE par segment", compte_ok_move());
      // ordre des OK MOVE
      bool ordre_ok = true; size_t k = 0;
      for (auto &l : lignes) if (l.second.rfind("OK MOVE", 0) == 0) {
        std::istringstream in(c.ordres[k]); std::string mm; double x, y; in >> mm >> x >> y;
        char att[64]; snprintf(att, sizeof att, "OK MOVE %.1f %.1f", x, y);
        if (l.second != att) ordre_ok = false;
        k++;
      }
      verifie(ordre_ok, "OK MOVE dans l'ordre des segments");
      verifie(fabs(s.duree - 0.010 - c.duree_att) < 0.15 || fabs(s.duree - c.duree_att) < 0.15, "durée conforme au plan", s.duree);
      // vitesse de pointe jamais dépassée ; accélération contrôlée sur les trajets d'un seul segment
      double pointe_max = 0;
      for (auto &o : c.ordres) { std::istringstream in(o); std::string mm; double x, y, v; in >> mm >> x >> y >> v; pointe_max = std::max(pointe_max, v); }
      verifie(s.vmax <= pointe_max * 1.03 + 1.0, "vitesse maximale ≤ pointe demandée (mm/s)", s.vmax);
      if (c.ordres.size() == 1) verifie(s.amax < 120 * 1.15, "accélération maximale ≈ 120 mm/s² (+15 %)", s.amax);
      construire_trace(c.x0, c.y0);
      size_t ij = 0;
      for (size_t i = 0; i + 1 < c.ordres.size(); i++) {
        std::istringstream in(c.ordres[i]); std::string mm; double jx, jy; in >> mm >> jx >> jy;
        double meilleur = 1e9, tj = 0;
        for (auto &p : trace) { double d = hypot(p.x - jx, p.y - jy); if (d < meilleur) { meilleur = d; tj = p.t; } }
        double attendue = c.jonctions[ij++];
        if (attendue <= V_DEPART_MM_S + 0.05) continue;  // arrêt prévu : rien à comparer
        // moyenne des vitesses sur les 30 ms avant et les 30 ms après : chaque demi-fenêtre reste sur un seul segment.
        // Rampe de 120 mm/s² vers la vitesse de jonction : moyenne = vj + a·w/2.
        const double w = 0.03;
        Pt p0 = pos_a(tj - w), p1 = pos_a(tj), p2 = pos_a(tj + w);
        double v_av = hypot(p1.x - p0.x, p1.y - p0.y) / w, v_ap = hypot(p2.x - p1.x, p2.y - p1.y) / w;
        double vj = (v_av + v_ap) / 2 - 120 * w / 2;
        char msg[128];
        snprintf(msg, sizeof msg, "vitesse à la jonction %zu (plan %.1f mm/s)", i + 1, attendue);
        verifie(fabs(vj - attendue) < 0.10 * attendue + 2.0, msg, vj);
        // aucun trou dans le flux de pas autour de la jonction (±50 ms)
        long tmin = (long)((tj - 0.05) / 25e-6), tmax = (long)((tj + 0.05) / 25e-6);
        long trou = 0, prec = -1;
        for (auto &f : fronts) if (f.t >= tmin && f.t <= tmax) { if (prec >= 0) trou = std::max(trou, f.t - prec); prec = f.t; }
        double trou_att_ms = 1000.0 / (attendue * PAS_PAR_MM) * 2.5;
        char msg2[128];
        snprintf(msg2, sizeof msg2, "pas d'arrêt à la jonction %zu : plus long intervalle entre pas (ms)", i + 1);
        verifie(trou * 0.025 <= trou_att_ms + 0.2, msg2, trou * 0.025);
      }
      if (periode == 2.0) { std::string f = std::string(dir) + "/trace_" + c.nom + ".csv"; sauve_trace(f.c_str()); }
      // DIR : jamais modifié à moins d'un tic d'un front STEP
      bool dir_ok = true;
      for (auto &d : chgDir) for (auto &f : fronts) if (f.moteur == d.moteur && labs(f.t - d.t) < 1) dir_ok = false;
      verifie(dir_ok, "DIR ne change jamais dans le même tic qu'un pas");
    }
  }

  // ---------------------------------------------------------------- C : le segment suivant n'arrive qu'après 100 ms
  printf("\nC. Premier MOVE seul (vs > 5), le suivant arrive 100 ms plus tard : le chariot l'attend, puis enchaîne\n");
  remise_a_zero(100, 100);
  {
    bool second = false;
    courir_jusqua_repos(8, 5, [&](double t) {
      static bool premier; if (t < 1e-6) premier = false;
      if (!premier && t >= 0.010) { ordreMove(200, 100, 60, 30, 120); premier = true; }
      if (!second && t >= 0.110) { ordreMove(200, 200, 60, 0, 120); second = true; }
    });
    Stat s = analyser(100, 100);
    verifie(fabs(s.xf - 200) < 0.05 && fabs(s.yf - 200) < 0.05, "arrivée en (200, 200)", hypot(s.xf - 200, s.yf - 200));
    verifie(compte_ok_move() == 2, "2 OK MOVE", compte_ok_move());
    construire_trace(100, 100);
    double meil = 1e9, tj = 0;
    for (auto &p : trace) { double d = hypot(p.x - 200, p.y - 100); if (d < meil) { meil = d; tj = p.t; } }
    verifie(vitesse_a(tj, 0.04) > 20, "passage du virage à plus de 20 mm/s (enchaîné)", vitesse_a(tj, 0.04));
    double premier_front = trace.size() > 1 ? trace[1].t : 0;
    verifie(premier_front > 0.09, "départ retardé en attendant le segment suivant (s)", premier_front);
  }

  printf("\nD. Premier MOVE seul avec vs = 30 et personne derrière : départ après 400 ms, arrêt au bout\n");
  remise_a_zero(100, 100);
  ordreMove(200, 100, 60, 30, 120);
  courir_jusqua_repos(8, 5);
  {
    Stat s = analyser(100, 100);
    construire_trace(100, 100);
    verifie(fabs(s.xf - 200) < 0.05, "arrivée exacte", s.xf);
    verifie(trace.size() > 1 && trace[1].t > 0.39 && trace[1].t < 0.45, "départ après ≈ 400 ms (s)", trace.size() > 1 ? trace[1].t : -1);
    double vfin = vitesse_a(trace.back().t - 0.05, 0.03);
    verifie(vfin < 12, "sortie à l'arrêt (pas à 30 mm/s) : vitesse juste avant la fin", vfin);
    verifie(compte_ok_move() == 1, "un OK MOVE", compte_ok_move());
  }

  // ---------------------------------------------------------------- E : STOP au milieu d'une chaîne
  printf("\nE. STOP au milieu d'un trajet enchaîné, puis nouveau trajet\n");
  remise_a_zero(100, 100);
  {
    const char *t[] = {"MOVE 200 100 60 34 120", "MOVE 200 200 60 34 120", "MOVE 100 200 60 0 120"};
    size_t k = 0; bool stop = false;
    courir(2.5, 5, [&](double tt) {
      while (k < 3 && tt >= 0.01 + k * 0.004) ordreMoveTexte(t[k++]);
      if (!stop && tt >= 1.5) { arreterTout(); stop = true; }
    });
    long f1 = fronts.size();
    courir(0.5, 5);
    verifie(fronts.size() == (size_t)f1 && !mvActif && fileNb == 0 && !segSuivantPret, "plus aucun pas après STOP");
    verifie(segSeq == segFinis && segAcquittes == segFinis, "compteurs de segments remis d'équerre");
    int avant = compte_ok_move();
    double xa = origX + (posA + posB) / (2.0 * PAS_PAR_MM), ya = origY + (posB - posA) / (2.0 * PAS_PAR_MM);
    ordreMove(xa + 50, ya, 60, 0, 120);
    courir_jusqua_repos(6, 5);
    verifie(compte_ok_move() == avant + 1, "le trajet suivant part et finit normalement (un OK MOVE de plus)", compte_ok_move() - avant);
    double xb = origX + (posA + posB) / (2.0 * PAS_PAR_MM);
    verifie(fabs(xb - (xa + 50)) < 0.05, "arrivée exacte après STOP", xb - xa);
  }

  // ---------------------------------------------------------------- F : fin de course touchée en cours de chaîne
  printf("\nF. Fin de course X− touchée pendant le 2e segment d'une chaîne\n");
  remise_a_zero(200, 100);
  {
    const char *t[] = {"MOVE 250 100 60 34 120", "MOVE 100 100 60 0 120"};
    size_t k = 0;
    courir(3.0, 5, [&](double tt) {
      while (k < 2 && tt >= 0.01 + k * 0.004) ordreMoveTexte(t[k++]);
      if (tt >= 2.2) gpio_in &= ~(1u << BROCHE_FDC_X);  // X− déclenché (niveau bas)
    });
    bool erreur = false;
    for (auto &l : lignes) if (l.second.rfind("ERR FDC", 0) == 0) erreur = true;
    verifie(erreur, "ERR FDC émis");
    verifie(!mvActif && !moveEnCours && fileNb == 0 && !segSuivantPret && !origineFaite, "tout est abandonné, HOME requis");
  }

  // ---------------------------------------------------------------- G : prise d'origine (trajetMm) toujours à l'arrêt, sans OK MOVE
  printf("\nG. trajetMm (prise d'origine) : segments successifs à l'arrêt, aucun OK MOVE parasite\n");
  remise_a_zero(100, 100);
  {
    int n = 0;
    for (int i = 0; i < 6; i++) {
      trajetMm(i % 2 ? 3 : -3, 0, 10, false);
      courir_jusqua_repos(2, 5);
      n++;
    }
    courir(0.2, 5);
    verifie(compte_ok_move() == 0, "aucun OK MOVE", compte_ok_move());
    double x = origX + (posA + posB) / (2.0 * PAS_PAR_MM);
    verifie(fabs(x - 100) < 0.05, "retour au point de départ", x);
    // puis un MOVE : un OK MOVE exactement
    ordreMove(150, 100, 60, 0, 120);
    courir_jusqua_repos(6, 5);
    verifie(compte_ok_move() == 1, "un MOVE ensuite : un OK MOVE", compte_ok_move());
  }

  // ---------------------------------------------------------------- H : demi-tour enchaîné (inversion de DIR à vitesse non nulle)
  printf("\nH. Demi-tour enchaîné à 20 mm/s : inversion des deux moteurs\n");
  remise_a_zero(100, 100);
  {
    ordreMove(160, 100, 60, 20, 120);
    ordreMove(100, 100, 60, 0, 120);
    courir_jusqua_repos(8, 5);
    Stat s = analyser(100, 100);
    verifie(fabs(s.xf - 100) < 0.05 && fabs(s.yf - 100) < 0.05, "retour exact", hypot(s.xf - 100, s.yf - 100));
    verifie(compte_ok_move() == 2, "2 OK MOVE", compte_ok_move());
    bool dir_ok = true;
    for (auto &d : chgDir) for (auto &f : fronts) if (f.moteur == d.moteur && labs(f.t - d.t) < 1) dir_ok = false;
    verifie(dir_ok, "DIR ne change jamais dans le même tic qu'un pas");
  }

  printf("\n%d vérification(s), %d échec(s)\n", essais, echecs);
  return echecs ? 1 : 0;
}
