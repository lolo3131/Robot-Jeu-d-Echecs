// ECHECS — firmware de l'ESP32 (échiquier connecté)
// Version 0.2.17 (23/12/2026) : origine faite et chariot à l'arrêt = LED 4 et 5 en pulsation verte lente (attente).
// Version 0.2.16 (23/12/2026) : LED de partie (LEDJ) : blanc, bleu et leurs mélanges (les deux camps) à 30 %.
// Version 0.2.15 (23/12/2026) : statut et HOME sur les LED 4 (X) et 5 (Y) ; jauge sur les LED 1, 2, 3, 6, 7, 8.
// Version 0.2.12 (23/12/2026) : chenillard bleu sur les 8 LED pendant la mise à jour par Bluetooth.
// Version 0.2.11 (23/12/2026) : liaison Bluetooth perdue = annonce relancée toutes les 3 s jusqu'à la reconnexion,
//                             LED 1 et 2 en pulsation bleue lente tant que rien n'est connecté (0.2.13).
// Version 0.2.10 (20/12/2026) : colonnes a à h inversées sur la nappe (connecteur non retournable) : a = 26 … h = 36.
// Version 0.2.9 (20/12/2026) : brochage « 8 et 8 » (câblage modifié le 20/12) et lecture de la matrice des cases.
//   STEP A 23, STEP B 22, DIR A 13, DIR B 15 (inchangée), fins de course X− 27 et Y− 14.
//   Rangées 1 à 8 : 21, 19, 18, 5, 17, 16, 4, 2 (drain ouvert) ; colonnes a à h : 36, 39, 34, 35, 32, 33, 25, 26.
//   CASES? → CASES <64 bits en hexadécimal> ; CASES est aussi envoyé seul à chaque changement (3 lectures identiques de suite).
// Version 0.2.8 (18/12/2026) : LED de partie. LEDJ r g b p (x8) : les 8 LED d'un coup, chacune avec sa couleur et une
//   période de pulsation p en ms (0 = fixe, sinon 400 à 10000). En mode appli, les changements sont fondus (300 ms)
//   et la pulsation est calculée ici : l'appli n'envoie un ordre qu'aux changements d'état.
// Version 0.2.7 (15/12/2026) : profil de vitesse. MOVE x y [v [vs [a]]] : v = vitesse de pointe, vs = vitesse en
//   fin de segment, a = accélération (mm/s²). Un segment qui sort à plus de V_DEPART_MM_S est suivi sans arrêt
//   par le MOVE suivant de la file : l'appli envoie tout le trajet d'un coup, avec une vitesse de passage
//   par virage (lente si le virage est serré). Sans vs ni a : comportement de la 0.2.6 (arrêt au bout de chaque MOVE).
//   La fin de rampe ne dépend plus du nombre de pas d'accélération : freinage calculé (vc² − v1²) / 2a.
// Version 0.2.0 (11/12/2026) : déplacements du chariot (HOME, MOVE, STOP, POS?).
//   CoreXY à fils mesuré le 11/12 ; prise d'origine à l'avant gauche (X− puis Y−, approche rapide puis lente,
//   course maximale de recherche : fins de course en C + NO, un fil coupé ne se voit pas) ;
//   liaison perdue → arrêt. Le servo de l'aimant viendra en 0.2.1 (MAG > 0 refusé).
// 0.1.7 : fins de course en C + NO.
// Liaison Bluetooth LE + mise à jour sans fil (OTA).
// 0.1.5 : plafond 10 %, LED 1 verte quand le firmware tourne.
// 0.1.6 : 16 bits parasites reçus avant chaque trame (essai du 06/12 : tout décalé de 2 octets, LED 1 au hasard).
//         Trame précédée de 300 µs à 0 (remise à zéro du ruban), trame entière en mémoire RMT
//         (4 blocs, pas de recharge sous interruption pendant le Bluetooth), ordre G, R, B rétabli.
// + 8 LED WS2812B sur TX0 (GPIO 1), pilotées par le RMT (étape Montage « LED de retour »).
//   TX0 sert aux LED : plus aucun message sur le port série USB (le téléversement USB reste possible).
// + test de câblage du CNC shield au brochage rév. N.8 et essai des moteurs (étape Montage
// « Alimentation et drivers »). DRV8825 en 1/16 de pas (cavalier M2 seul) : 3 200 pas par tour.
// Le cerveau est dans l'appli : l'ESP32 exécute des ordres simples.
//
// Carte : ESP32 WROOM-32 (« ESP32 Dev Module »), schéma de partition « Minimal SPIFFS »
// (2 emplacements d'appli de 1,9 Mo, nécessaires à la mise à jour sans fil).
// Cœur Arduino ESP32 4.x : nouvelle bibliothèque Bluetooth (BLE.h, objets « poignées »).
//
// Liaison : service UART au format Nordic.
//   6e400002 (écrit par l'appli)   : ordres texte, une ligne par ordre, terminée par \n
//   6e400003 (notifié par l'ESP32) : réponses et événements texte
//   6e400004 (écrit par l'appli)   : données binaires de mise à jour (sans réponse)
//
// Ordres de la version 0.1 :
//   PING n                  -> PONG n
//   ID?                     -> ID ECHECS <version> <date de compilation>
//   FDC?                    -> FDC x y (fins de course X− et Y− : 1 = déclenché ; contacts C + NO depuis la 0.1.7)
//   BRUT?                   -> BRUT x y (niveaux bruts de GPIO 16 et 4)
//   SORTIE <nom> 0|1        -> OK SORTIE <nom> <v> ; nom = STEPA, STEPB, DIRA, DIRB ou TOUT
//   SORTIES?                -> SORTIES stepA stepB dirA dirB
//   PAS A|B <±n> [µs]       -> OK PAS A|B n µs : n impulsions STEP (signe = DIR : + met DIR à 1),
//                              demi-période en µs (défaut 500, soit 1 000 pas/s)
//   EN 0|1                  -> OK EN v (sans effet : cavalier EN–GND, drivers toujours actifs)
//   LED <n> <r> <g> <b>     -> OK LED n r g b : LED n (1..8, 0 = toutes), couleur 0..255 par canal,
//                              ramenée par le firmware au plafond de 10 % (≈ 50 mA au plus pour 8 LED)
//   LEDJ r g b p (x8)       -> OK LEDJ : les 8 LED d'un coup (LED 1 à 8, 32 nombres), p = période de pulsation
//                              en ms (0 = fixe ; 400 à 10000 sinon). Donne les LED à l'appli comme LED n r g b.
//   LED STATUT              -> OK LED STATUT : rend les LED au statut (fin de partie). Tout autre ordre LED
//                              les donne à l'appli (partie lancée) jusqu'à LED STATUT, HOME ou perte de liaison.
//   LEDS?                   -> LEDS <nombre> <plafond en %>
//   OTA BEGIN <taille> <md5>-> OK OTA PRET, puis OTA ACK <octets reçus> tous les 4 ko
//   OTA END                 -> OK OTA FIN puis redémarrage, ou ERR OTA <raison>
//   OTA ABORT               -> OK OTA ANNULE
// Ordres de la version 0.2 :
//   HOME                    -> OK HOME puis POS x y (ou ERR HOME <raison>) ; obligatoire avant MOVE.
//                              Depuis 0.2.19, rangement près des micro-interrupteurs : ORIGINE + 3 mm sur X et Y.
//   MOVE x y [v [vs [a]]]   -> POS x y toutes les 100 ms pendant le trajet, puis OK MOVE x y (un par MOVE, dans l'ordre)
//                              (mm, repère du plateau ; v en mm/s, 90 par défaut, 150 au plus ;
//                              vs : vitesse de sortie, 0 = arrêt ; > 5 mm/s : enchaîne sur le MOVE suivant sans s'arrêter ;
//                              a : accélération en mm/s², 400 par défaut, de 20 à 2000) ;
//                              ERR HOME requis avant MOVE, ERR hors course ; jusqu'à 16 MOVE en file
//   STOP                    -> OK STOP (arrêt immédiat, file vidée ; prise d'origine annulée)
//   POS?                    -> POS x y
//   MAG p                   -> OK MAG p : électroaimant, 0..100 % (100 % = 68 % de PWM, ≈ 12 V) ;
//                              coupé par STOP, liaison perdue, OTA, ou au bout de 30 s (0.2.2)
//   COURSE?                 -> COURSE xmin xmax ymin ymax ; COURSE xmin xmax ymin ymax -> OK COURSE … (mémorisé)
//   ORIGINE?                -> ORIGINE x y (coordonnées données au chariot après HOME) ;
//   ORIGINE x y             -> OK ORIGINE x y (mémorisé ; refaire HOME)
//   COINS?                  -> COINS a1x a1y h1x h1y a8x a8y h8x h8y, ou COINS AUCUN
//   COINS <8 valeurs>       -> OK COINS (0.2.14) : calibrage des 4 coins (mm), mémorisé et partagé par les applis ;
//                              le firmware ne s'en sert pas, « - - » pour h1 ou a8 non mesuré
// PAS refusé pendant un trajet ; il annule l'origine (HOME requis ensuite).

#include <Arduino.h>
#include <BLE.h>
#include <Update.h>
#include <Preferences.h>
#include "soc/gpio_reg.h"
#include "freertos/ringbuf.h"

#define VERSION "0.2.19"
#define NOM_BLE "ECHECS"

// Brochage rév. N.8, plan « 8 et 8 » du 20/12/2026 (CNC shield V3 câblé comme pour un Uno).
// Toutes ces broches sont < 32 : elles passent par les registres GPIO_OUT / GPIO_IN (bloc MOUVEMENT).
#define BROCHE_STEP_A 23   // X.STEP du shield (D2)
#define BROCHE_STEP_B 22   // Y.STEP (D3)
#define BROCHE_DIR_A 13    // X.DIR (D5)
#define BROCHE_DIR_B 15    // Y.DIR (D6)
// Fins de course X− et Y− : contacts C + NC vers la masse, tirage interne.
// Au repos le contact est fermé (niveau bas) ; déclenché ou débranché, niveau haut.
#define BROCHE_FDC_X 27    // shield D9
#define BROCHE_FDC_Y 14    // shield D10
// 0.1.7 : micro-rupteurs câblés en C + NO (11/12/2026) : contact fermé à la masse = déclenché.
// Attention : un fil coupé se lit « repos » (non détecté).
#define FDC_DECLENCHE LOW
// LED WS2812B en chaîne sur TX0 (JD 3) : R3 330 Ω en série côté LED, + par D2 1N4148 depuis le 5 V du module CPT.
// Électroaimant : GPIO 12 -> R1 -> grille de Q1 (R2 vers la masse : coupé au démarrage). D1 SB5100.
#define BROCHE_MAG 12
#define MAG_FREQ 20000                // PWM 20 kHz, inaudible
#define MAG_PLAFOND 0.68f             // bus ≈ 17,6 V, bobine 12 V
#define MAG_DUREE_MAX 30000UL         // coupure automatique (ms)
#define BROCHE_LED 1
#define NB_LED 8
#define PLAFOND_LED 26     // 26 / 255 = 10 % : ≈ 6 mA par LED en blanc, ≈ 50 mA pour les 8

// TX0 est pris par les LED : le journal série est coupé (le port série n'est jamais ouvert).
// Déclarations en avant : arduino-cli place les prototypes des fonctions avant les définitions de ces types.
struct Seg;
struct Cible;

struct JournalMuet {
  template <typename... T> void print(T...) {}
  template <typename... T> void println(T...) {}
  template <typename... T> void printf(T...) {}
};
static JournalMuet journal;

static const int SORTIES[4] = {BROCHE_STEP_A, BROCHE_STEP_B, BROCHE_DIR_A, BROCHE_DIR_B};
static const char *NOMS_SORTIES[4] = {"STEPA", "STEPB", "DIRA", "DIRB"};

static const BLEUUID UUID_SERVICE("6e400001-b5a3-f393-e0a9-e50e24dcca9e");
static const BLEUUID UUID_RX("6e400002-b5a3-f393-e0a9-e50e24dcca9e");
static const BLEUUID UUID_TX("6e400003-b5a3-f393-e0a9-e50e24dcca9e");
static const BLEUUID UUID_OTA("6e400004-b5a3-f393-e0a9-e50e24dcca9e");

static BLECharacteristic caracTx;
static volatile bool connecte = false;
static volatile bool deconnexion = false;

static int magPuissance = 0;          // demande 0..100
static unsigned long magDepuis = 0;

static void magAppliquer(int p) {
  magPuissance = constrain(p, 0, 100);
  ledcWrite(BROCHE_MAG, (uint32_t)lroundf(magPuissance * MAG_PLAFOND * 255.0f / 100.0f));
  magDepuis = millis();
}

// Ordres texte reçus (remplis par le Bluetooth, vidés par loop()).
static portMUX_TYPE verrou = portMUX_INITIALIZER_UNLOCKED;
static String tamponOrdres;

// Données de mise à jour (tampon circulaire entre le Bluetooth et loop()).
static RingbufHandle_t tamponOta = nullptr;
static bool otaEnCours = false;
static size_t otaTotal = 0;
static size_t otaRecu = 0;
static size_t otaDernierAck = 0;
static bool redemarrer = false;
static unsigned long redemarrerA = 0;

// ---------------------------------------------------------------- LED WS2812B (RMT, 10 MHz : 100 ns par tic)
static uint8_t couleurs[NB_LED][3];          // r, g, b demandés (0..255)
#define SYMB_RAZ 2                            // 2 symboles à 0 = 300 µs avant les données
static rmt_data_t trameLed[SYMB_RAZ + NB_LED * 24];
static bool ledPret = false;
static uint16_t periodeLed[NB_LED];  // pulsation des LED en mode appli (ms, 0 = fixe) : ordre LEDJ
static bool ledManuel = false;       // l'appli a pris les LED (partie lancée) : plus de statut
static uint32_t ledEchecDebut = 0;   // début de l'alerte « HOME raté » (0 = aucune)

static void ledTrame(const uint8_t val[NB_LED][3]) {
  if (!ledPret) return;
  int k = 0;
  for (; k < SYMB_RAZ; k++) {
    trameLed[k].level0 = 0;
    trameLed[k].duration0 = 750;
    trameLed[k].level1 = 0;
    trameLed[k].duration1 = 750;
  }
  for (int i = 0; i < NB_LED; i++) {
    const uint8_t grb[3] = {val[i][1], val[i][0], val[i][2]};  // ordre des WS2812B : G, R, B (confirmé le 06/12)
    for (int c = 0; c < 3; c++) {
      uint8_t v = grb[c];
      for (int b = 7; b >= 0; b--) {
        bool un = (v >> b) & 1;
        trameLed[k].level0 = 1;
        trameLed[k].duration0 = un ? 8 : 4;   // 1 : 800 ns haut ; 0 : 400 ns haut
        trameLed[k].level1 = 0;
        trameLed[k].duration1 = un ? 4 : 8;   // puis 400 / 800 ns bas
        k++;
      }
    }
  }
  rmtWrite(BROCHE_LED, trameLed, SYMB_RAZ + NB_LED * 24, RMT_WAIT_FOR_EVER);
  delayMicroseconds(300);  // remise à zéro de la chaîne (≥ 280 µs pour les WS2812B récentes)
}

static void ledEnvoyer() {
  uint8_t val[NB_LED][3];
  for (int i = 0; i < NB_LED; i++)
    for (int c = 0; c < 3; c++) val[i][c] = (uint16_t)couleurs[i][c] * PLAFOND_LED / 255;
  ledTrame(val);
}

// Couleurs des camps (blanc, bleu et les mélanges des deux sur la barre) ramenées à 30 %. Les autres
// couleurs (vert, orange, rouge...) passent telles quelles. Reconnaissance : g = r + (b - r) x 40 / 255.
static void attenuerCamps(long *c) {
  long ecart = c[1] * 255 - (c[0] * 255 + (c[2] - c[0]) * 40);
  if (c[2] <= 0 || c[0] > c[2] || ecart < -510 || ecart > 510) return;
  for (int k = 0; k < 3; k++) c[k] = (c[k] * 3 + 5) / 10;
}

static void ledDemarrer() {
  ledPret = rmtInit(BROCHE_LED, RMT_TX_MODE, RMT_MEM_NUM_BLOCKS_4, 10000000);  // 256 symboles ≥ 194
  memset(couleurs, 0, sizeof(couleurs));
  ledEnvoyer();
  delay(2);
  ledEnvoyer();
}

static void dire(const String &ligne) {
  if (!connecte || !caracTx) return;
  String l = ligne + "\n";
  caracTx.notify(reinterpret_cast<const uint8_t *>(l.c_str()), l.length());
  journal.print("<< ");
  journal.print(l);
}

// ==== DEBUT MATRICE (0.2.9) : lecture des 64 ampoules reed, une diode 1N4148 par case (anode côté ampoule).
// Rangées 1 à 8 : sorties à drain ouvert, une seule tirée à 0 à la fois (les autres en haute impédance).
// Colonnes a à h : entrées, 0 = ampoule fermée = case occupée.
//   Nappe en sens inverse (0.2.10) : a = 26, b = 25, c = 33, d = 32, e = 35, f = 34, g = 39, h = 36.
//   36, 39, 34, 35 (colonnes h, g, f, e) : entrées seules, tirage externe 10 kΩ au 3,3 V (R30 à R33) ;
//   32, 33, 25, 26 (colonnes d, c, b, a) : 4 résistances externes 10 kΩ ajoutées ensuite, en plus du tirage interne.
// Bit n du résultat : colonne n % 8 (a = 0), rangée n / 8 (rangée 1 = 0), comme Geometrie.versHex de l'appli.
static const int BROCHES_RANGEES[8] = {21, 19, 18, 5, 17, 16, 4, 2};
static const int BROCHES_COLONNES[8] = {26, 25, 33, 32, 35, 34, 39, 36};
#define CASES_PERIODE_MS 50   // une lecture toutes les 50 ms
#define CASES_STABLE 3        // anti-rebond : 3 lectures identiques de suite
#define CASES_ATTENTE_US 60   // attente après le passage d'une rangée à 0

static uint64_t casesStables = 0, casesCandidat = 0;
static uint8_t casesCompte = 0;
static unsigned long casesDerniere = 0;

static uint64_t casesLire() {
  uint64_t m = 0;
  for (int r = 0; r < 8; r++) {
    digitalWrite(BROCHES_RANGEES[r], LOW);
    delayMicroseconds(CASES_ATTENTE_US);
    for (int c = 0; c < 8; c++) {
      if (digitalRead(BROCHES_COLONNES[c]) == LOW) m |= (uint64_t)1 << (r * 8 + c);
    }
    digitalWrite(BROCHES_RANGEES[r], HIGH);  // drain ouvert : haute impédance
  }
  return m;
}

static String casesHex(uint64_t m) {
  char t[17];
  snprintf(t, sizeof t, "%08lX%08lX", (unsigned long)(m >> 32), (unsigned long)(m & 0xFFFFFFFFUL));
  return String(t);
}

static void casesInit() {
  for (int r = 0; r < 8; r++) {
    pinMode(BROCHES_RANGEES[r], OUTPUT_OPEN_DRAIN);
    digitalWrite(BROCHES_RANGEES[r], HIGH);
  }
  for (int c = 0; c < 8; c++) pinMode(BROCHES_COLONNES[c], BROCHES_COLONNES[c] >= 34 ? INPUT : INPUT_PULLUP);  // 34 à 39 : entrées seules, tirage externe
  delayMicroseconds(200);
  casesStables = casesCandidat = casesLire();
  casesCompte = 0;
}

// Appelée par loop() : annonce un changement seulement après CASES_STABLE lectures identiques.
static void casesSurveiller() {
  unsigned long t = millis();
  if (t - casesDerniere < CASES_PERIODE_MS) return;
  casesDerniere = t;
  uint64_t m = casesLire();
  if (m == casesStables) { casesCandidat = m; casesCompte = 0; return; }
  if (m != casesCandidat) { casesCandidat = m; casesCompte = 1; return; }
  if (++casesCompte >= CASES_STABLE) {
    casesStables = m;
    casesCompte = 0;
    dire(String("CASES ") + casesHex(m));
  }
}
// ==== FIN MATRICE

// ---------------------------------------------------------------- Mouvement (0.2)
// CoreXY à fils (mesuré le 11/12/2026) : x vers la droite, y vers le fond (loin de l'électronique).
//   A + = droite + avant, B + = droite + arrière ;
//   ΔA = Δx − Δy, ΔB = Δx + Δy (mm de fil) ; Δx = (ΔA + ΔB) / 2, Δy = (ΔB − ΔA) / 2.
//   DIR à 1 = sens + (ordre PAS de la 0.1.3).
// Cabestans R 15 : 3 200 / (2π × 15) = 33,953 pas par mm de fil.
// Moteurs pas à pas pilotés par une interruption de minuterie à 40 kHz (Bresenham + rampe trapézoïdale
// en virgule fixe : pas de flottants sous interruption).
#define PAS_PAR_MM 33.9531f
#define F_TIC 40000UL
#define ACCEL_MM_S2 400.0f      // accélération du chariot
#define ACCEL_MIN 20.0f         // bornes de l'accélération demandée par MOVE (mm/s²)
#define ACCEL_MAX 2000.0f
#define ATTENTE_SUITE_MS 400    // un segment qui sort en vitesse attend au plus 400 ms que le suivant arrive
#define V_DEPART_MM_S 5.0f      // vitesse de départ et d'arrivée
#define V_MAX_MM_S 150.0f
#define V_RECHERCHE 25.0f       // prise d'origine : approche rapide
#define V_LENTE 3.0f            // prise d'origine : approche lente
#define COURSE_RECHERCHE_X 420.0f
#define COURSE_RECHERCHE_Y 500.0f
// Après la prise d'origine, le chariot va se garer en a1 : trop près des micro-rupteurs,
// les vibrations donnaient de fausses détections (11/12/2026).

static Preferences reglages;
// Coordonnées du chariot après la prise d'origine (point de bascule + 1 mm) et course logicielle,
// dans le repère du plateau (coin de a1 = 0, cases de 50 mm). Valeurs théoriques du 13/12/2026, à calibrer.
static float origX = 24.25f, origY = -25.0f;
static float limXmin = 25.0f, limXmax = 375.0f, limYmin = -25.0f, limYmax = 425.0f;

// ==== DEBUT MOUVEMENT (0.2.7) : ce bloc est compilé tel quel sur ordinateur par firmware/essais/lancer.sh
// Un trajet est une suite de segments droits. Chaque segment a une vitesse d'entrée v0, une vitesse de pointe vc
// et une vitesse de sortie v1 ; la sortie d'un segment est l'entrée du suivant, sans arrêt entre les deux :
// la boucle principale prépare le segment suivant pendant que le courant tourne, l'interruption le charge
// au dernier pas (un tic de 25 µs plus tard, STEP déjà retombé). Rampes à accélération constante a :
// accélération sur (vc² − v0²) / 2a, freinage sur (vc² − v1²) / 2a ; si la ligne est trop courte pour atteindre
// la vitesse demandée, la pointe est celle d'un triangle : vp² = (2aL + v0² + v1²) / 2.
static hw_timer_t *minuterie = nullptr;
static volatile bool mvActif = false;
static volatile bool mvArretFdc = false;
static volatile int32_t posA = 0, posB = 0;  // pas depuis l'origine
static volatile uint32_t mvN = 0, mvFait = 0, mvNA = 0, mvNB = 0, mvAccA = 0, mvAccB = 0;
static volatile int32_t mvSensA = 1, mvSensB = 1;
static volatile uint32_t mvPhase = 0, mvInc = 0, mvIncMax = 0, mvIncFin = 0, mvDInc = 0, mvNDecel = 0;
static volatile bool mvDecel = false, mvImpulsion = false;
static volatile uint32_t mvEnAttente = 0;
static volatile bool mvLimX = false, mvLimY = false;  // arrêt si X− / Y− déclenché pendant ce trajet
static volatile bool mvFini = false;                  // dernier pas du segment fait : enchaînement ou arrêt au tic suivant
static volatile uint32_t segFinis = 0;                // segments terminés, comptés par l'interruption

// Un segment prêt à partir (entiers seulement : l'interruption le recopie).
struct Seg {
  uint32_t n, nA, nB;  // pas du moteur principal, de A, de B
  uint32_t incDep, incMax, incFin, dInc, nDecel;
  int32_t sensA, sensB;
  bool dirA, dirB, limX, limY;
};
static Seg segSuivant;  // préparé par la boucle principale, pris par l'interruption à la fin du segment courant
static volatile bool segSuivantPret = false;

static inline bool fdcX() { return ((REG_READ(GPIO_IN_REG) >> BROCHE_FDC_X) & 1) == (FDC_DECLENCHE == HIGH ? 1 : 0); }
static inline bool fdcY() { return ((REG_READ(GPIO_IN_REG) >> BROCHE_FDC_Y) & 1) == (FDC_DECLENCHE == HIGH ? 1 : 0); }

static void IRAM_ATTR chargerChamps(const Seg &s) {
  mvSensA = s.sensA; mvSensB = s.sensB;
  mvNA = s.nA; mvNB = s.nB; mvN = s.n; mvFait = 0;
  mvAccA = s.n / 2; mvAccB = s.n / 2;
  mvIncMax = s.incMax; mvIncFin = s.incFin; mvDInc = s.dInc; mvNDecel = s.nDecel;
  mvInc = s.incDep; mvEnAttente = 0; mvDecel = false;
  mvLimX = s.limX; mvLimY = s.limY;
}

// Enchaînement sous interruption : DIR change un tic après la retombée de STEP, le premier pas du segment
// suivant vient au plus tôt un tic plus tard (25 µs : bien au-delà des 650 ns exigés par le DRV8825).
static void IRAM_ATTR chargerSegIsr(const Seg &s) {
  if (s.dirA) REG_WRITE(GPIO_OUT_W1TS_REG, 1UL << BROCHE_DIR_A); else REG_WRITE(GPIO_OUT_W1TC_REG, 1UL << BROCHE_DIR_A);
  if (s.dirB) REG_WRITE(GPIO_OUT_W1TS_REG, 1UL << BROCHE_DIR_B); else REG_WRITE(GPIO_OUT_W1TC_REG, 1UL << BROCHE_DIR_B);
  chargerChamps(s);
}

static void IRAM_ATTR tic() {
  if (!mvActif) return;
  bool vientDeBaisser = false;
  if (mvImpulsion) {
    REG_WRITE(GPIO_OUT_W1TC_REG, (1UL << BROCHE_STEP_A) | (1UL << BROCHE_STEP_B));
    mvImpulsion = false;
    vientDeBaisser = true;
  }
  if ((mvLimX && fdcX()) || (mvLimY && fdcY())) {
    mvActif = false;
    mvArretFdc = true;
    return;
  }
  if (mvFini) {
    mvFini = false;
    if (segSuivantPret) {
      chargerSegIsr(segSuivant);
      segSuivantPret = false;
    } else {
      mvActif = false;
    }
    return;
  }
  uint32_t p = mvPhase + mvInc;
  if (p < mvPhase) mvEnAttente++;
  mvPhase = p;
  if (mvEnAttente && !vientDeBaisser) {
    mvEnAttente--;
    uint32_t masque = 0;
    mvAccA += mvNA;
    if (mvAccA >= mvN) { mvAccA -= mvN; masque |= 1UL << BROCHE_STEP_A; posA += mvSensA; }
    mvAccB += mvNB;
    if (mvAccB >= mvN) { mvAccB -= mvN; masque |= 1UL << BROCHE_STEP_B; posB += mvSensB; }
    if (masque) { REG_WRITE(GPIO_OUT_W1TS_REG, masque); mvImpulsion = true; }
    mvFait++;
    if (mvFait >= mvN) { segFinis++; mvFini = true; return; }
  }
  // rampe : accélère jusqu'à la pointe, freine à partir du pas calculé pour arriver à la vitesse de sortie
  if (!mvDecel && mvFait >= mvNDecel) mvDecel = true;
  if (mvDecel) {
    mvInc = (mvInc > mvIncFin + mvDInc) ? mvInc - mvDInc : mvIncFin;
  } else if (mvInc < mvIncMax) {
    mvInc = (mvIncMax - mvInc > mvDInc) ? mvInc + mvDInc : mvIncMax;
  }
}

static uint32_t incPour(float pasParS) {
  double v = (double)pasParS * 4294967296.0 / F_TIC;
  if (v > 2147483647.0) v = 2147483647.0;  // au plus un pas tous les 2 tics (20 kHz)
  if (v < 1.0) v = 1.0;
  return (uint32_t)v;
}

static float posX() { return origX + (float)(posA + posB) / (2.0f * PAS_PAR_MM); }
static float posY() { return origY + (float)(posB - posA) / (2.0f * PAS_PAR_MM); }

// Calcule un segment relatif en pas de moteur. v : vitesse de pointe demandée (mm/s le long du trajet) ;
// v0, v1 : vitesses d'entrée et de sortie (< 0 : à l'arrêt, c'est-à-dire V_DEPART_MM_S) ; acc en mm/s².
// Les vitesses sont ramenées à ce que la distance permet ; *v1Reel rend la vitesse de sortie retenue.
static bool preparerSeg(Seg &s, int32_t dA, int32_t dB, float v, float v0, float v1, float acc,
                        bool limX, bool limY, float *v1Reel) {
  uint32_t nA = dA < 0 ? -dA : dA, nB = dB < 0 ? -dB : dB;
  uint32_t n = nA > nB ? nA : nB;
  if (n == 0) return false;
  float dx = (float)(dA + dB) / (2.0f * PAS_PAR_MM), dy = (float)(dB - dA) / (2.0f * PAS_PAR_MM);
  float lg = sqrtf(dx * dx + dy * dy);
  float k = lg > 0.001f ? n / lg : PAS_PAR_MM;  // pas du moteur principal par mm de trajet
  if (v > V_MAX_MM_S) v = V_MAX_MM_S;
  if (v < 0.5f) v = 0.5f;
  if (acc < ACCEL_MIN) acc = ACCEL_MIN;
  if (acc > ACCEL_MAX) acc = ACCEL_MAX;
  float vArret = V_DEPART_MM_S < v ? V_DEPART_MM_S : v;
  if (v0 < 0.0f) v0 = vArret;
  if (v1 < 0.0f) v1 = vArret;
  if (v0 > V_MAX_MM_S) v0 = V_MAX_MM_S;
  if (v1 > V_MAX_MM_S) v1 = V_MAX_MM_S;
  float d2 = 2.0f * acc * lg;
  if (v1 * v1 > v0 * v0 + d2) v1 = sqrtf(v0 * v0 + d2);        // pas assez de distance pour accélérer jusque-là
  else if (v0 * v0 > v1 * v1 + d2) v1 = sqrtf(v0 * v0 - d2);   // ni pour freiner jusque-là : sortie plus rapide
  float vp = sqrtf((d2 + v0 * v0 + v1 * v1) / 2.0f);           // pointe d'un trajet en triangle
  float vc = v < vp ? v : vp;
  if (vc < v0) vc = v0;
  if (vc < v1) vc = v1;
  float nd = (float)n - (vc * vc - v1 * v1) / (2.0f * acc) * k;
  s.nDecel = nd <= 0.0f ? 0 : (uint32_t)lroundf(nd);
  s.n = n; s.nA = nA; s.nB = nB;
  s.sensA = dA >= 0 ? 1 : -1; s.sensB = dB >= 0 ? 1 : -1;
  s.dirA = dA >= 0; s.dirB = dB >= 0;
  s.limX = limX; s.limY = limY;
  s.incDep = incPour(v0 * k);
  s.incMax = incPour(vc * k);
  s.incFin = incPour(v1 * k);
  double d = (double)acc * k * 4294967296.0 / ((double)F_TIC * F_TIC);
  s.dInc = d < 1.0 ? 1 : (uint32_t)d;
  if (v1Reel) *v1Reel = v1;
  return true;
}

// Départ à l'arrêt (mvActif faux) : DIR d'abord, 5 µs de réserve, puis tout le reste.
static void appliquerSegDepart(const Seg &s) {
  digitalWrite(BROCHE_DIR_A, s.dirA ? HIGH : LOW);
  digitalWrite(BROCHE_DIR_B, s.dirB ? HIGH : LOW);
  delayMicroseconds(5);
  chargerChamps(s);
  mvPhase = 0; mvImpulsion = false; mvFini = false; segSuivantPret = false;
  mvArretFdc = false;
  mvActif = true;
}

// ---- file des MOVE : x y en mm, v pointe (mm/s), vs vitesse de sortie (0 = arrêt), a accélération (0 = défaut)
struct Cible { float x, y, v, vs, a; };
static Cible file[16];
static int fileDebut = 0, fileNb = 0;
static bool origineFaite = false;
static bool moveEnCours = false;
static unsigned long dernierPos = 0;
static bool attenteEnCours = false;      // départ retardé : on attend que le MOVE suivant arrive
static unsigned long attenteDebut = 0;

// Ce que la boucle principale sait de chaque segment lancé (le numéro de segment modulo 4 donne la case).
struct Plan { Cible cible; bool ack, chaine; float vs; int32_t finA, finB; };
static Plan planFile[4];
static uint32_t segSeq = 0;         // segments lancés ou préparés
static uint32_t segAcquittes = 0;   // segments dont l'OK MOVE est parti

static bool lancerSeg(int32_t dA, int32_t dB, float v, bool limX, bool limY, float vs, float acc,
                      const Cible *c, int32_t finA, int32_t finB) {
  if (mvActif) return false;
  Seg s;
  float v1 = 0;
  bool chaine = c != nullptr && vs > V_DEPART_MM_S + 0.01f;
  if (!preparerSeg(s, dA, dB, v, -1.0f, chaine ? vs : -1.0f, acc, limX, limY, &v1)) return false;
  segSeq = segFinis;
  Plan &p = planFile[segSeq & 3];
  p.cible = c != nullptr ? *c : Cible{0, 0, 0, 0, 0};
  p.ack = c != nullptr;
  p.chaine = chaine && v1 > V_DEPART_MM_S + 0.01f;
  p.vs = v1; p.finA = finA; p.finB = finB;
  segSeq++;
  appliquerSegDepart(s);
  return true;
}

// Trajet relatif en pas de moteur, à l'arrêt à chaque bout (prise d'origine, rangement).
static bool trajetPas(int32_t dA, int32_t dB, float v, bool limX, bool limY) {
  return lancerSeg(dA, dB, v, limX, limY, 0.0f, ACCEL_MM_S2, nullptr, posA + dA, posB + dB);
}

static bool trajetMm(float dx, float dy, float v, bool arretFdc) {
  int32_t dA = lroundf((dx - dy) * PAS_PAR_MM), dB = lroundf((dx + dy) * PAS_PAR_MM);
  return trajetPas(dA, dB, v, arretFdc && dx < 0, arretFdc && dy < 0);
}

// Appelé quand l'interruption est arrêtée (STOP, fin de course, nouvelle prise d'origine) : oublie tout.
static void mouvementAbandonne() {
  fileNb = 0;
  moveEnCours = false;
  segSuivantPret = false;
  mvFini = false;
  segSeq = segFinis;
  segAcquittes = segFinis;
  attenteEnCours = false;
}

// Suite des MOVE, appelée à chaque passage de la boucle principale.
static void suiteMove() {
  if (segSeq - segAcquittes > 4) segAcquittes = segSeq - 4;
  // 1. segments terminés : un POS puis un OK MOVE chacun
  while (segAcquittes != segFinis) {
    const Plan &p = planFile[segAcquittes & 3];
    segAcquittes++;
    if (p.ack) {
      dire(String("POS ") + String(posX(), 1) + " " + String(posY(), 1));
      dire(String("OK MOVE ") + String(p.cible.x, 1) + " " + String(p.cible.y, 1));
    }
  }
  bool toutAcquitte = (segAcquittes == segFinis);
  // 2. plus rien ne tourne : fin du trajet, ou fin de course touchée
  if (moveEnCours && !mvActif) {
    if (mvArretFdc) {
      mouvementAbandonne();
      origineFaite = false;
      dire("ERR FDC fin de course touchee pendant MOVE, HOME requis");
    } else if (toutAcquitte) {
      moveEnCours = false;
    }
  }
  // 3. départ à l'arrêt. Un segment qui doit sortir en vitesse attend que le suivant soit arrivé (400 ms au plus).
  if (!moveEnCours && !mvActif && toutAcquitte && fileNb > 0) {
    Cible c = file[fileDebut];
    bool attend = c.vs > V_DEPART_MM_S + 0.01f && fileNb < 2;
    if (attend && !attenteEnCours) { attenteEnCours = true; attenteDebut = millis(); }
    if (!attend || millis() - attenteDebut >= ATTENTE_SUITE_MS) {
      attenteEnCours = false;
      fileDebut = (fileDebut + 1) % 16;
      fileNb--;
      int32_t cA = lroundf(((c.x - origX) - (c.y - origY)) * PAS_PAR_MM);
      int32_t cB = lroundf(((c.x - origX) + (c.y - origY)) * PAS_PAR_MM);
      int32_t dA = cA - posA, dB = cB - posB;
      float dx = (float)(dA + dB) / 2, dy = (float)(dB - dA) / 2;
      if (lancerSeg(dA, dB, c.v, dx < 0, dy < 0, fileNb > 0 ? c.vs : 0.0f,
                    c.a > 0 ? c.a : ACCEL_MM_S2, &c, cA, cB)) {
        moveEnCours = true;
      } else {
        dire(String("OK MOVE ") + String(c.x, 1) + " " + String(c.y, 1));
      }
    }
  // 4. le segment courant sort en vitesse : on prépare le suivant pendant qu'il tourne
  } else if (mvActif && !segSuivantPret && fileNb > 0) {
    uint32_t courant = segFinis;
    const Plan pc = planFile[courant & 3];
    if (segSeq == courant + 1 && pc.chaine && segSeq - segAcquittes < 4) {
      Cible c = file[fileDebut];
      int32_t cA = lroundf(((c.x - origX) - (c.y - origY)) * PAS_PAR_MM);
      int32_t cB = lroundf(((c.x - origX) + (c.y - origY)) * PAS_PAR_MM);
      int32_t dA = cA - pc.finA, dB = cB - pc.finB;
      float dx = (float)(dA + dB) / 2, dy = (float)(dB - dA) / 2;
      bool veut = c.vs > V_DEPART_MM_S + 0.01f;   // l'appli annonce un segment derrière celui-ci
      bool chaine = veut && fileNb > 1;
      // Ce segment doit sortir en vitesse mais le suivant n'est pas encore arrivé (Bluetooth) : on attend,
      // tant qu'il reste plus de 150 ms au segment courant ; ensuite, ce segment s'arrêtera au bout.
      float vit = (float)mvInc * (float)F_TIC / 4294967296.0f;  // pas/s du moteur principal
      float reste = (float)(mvN - mvFait) / (vit > 1.0f ? vit : 1.0f);
      bool pret = !veut || chaine || reste <= 0.15f;
      Seg s;
      float v1 = 0;
      if (pret && preparerSeg(s, dA, dB, c.v, pc.vs, chaine ? c.vs : -1.0f, c.a > 0 ? c.a : ACCEL_MM_S2,
                              dx < 0, dy < 0, &v1)) {
        Plan &pn = planFile[segSeq & 3];
        pn.cible = c; pn.ack = true;
        pn.chaine = chaine && v1 > V_DEPART_MM_S + 0.01f;
        pn.vs = v1; pn.finA = cA; pn.finB = cB;
        bool pris = false;
        portENTER_CRITICAL(&verrou);
        if (mvActif && !mvFini && segFinis == courant && !segSuivantPret) {
          segSuivant = s;
          segSuivantPret = true;
          segSeq++;
          pris = true;
        }
        portEXIT_CRITICAL(&verrou);
        if (pris) {
          fileDebut = (fileDebut + 1) % 16;
          fileNb--;
        }
      }
    }
  }
  if (mvActif && millis() - dernierPos >= 100) {
    dernierPos = millis();
    dire(String("POS ") + String(posX(), 1) + " " + String(posY(), 1));
  }
}
// ==== FIN MOUVEMENT

// ---- prise d'origine (machine à états, sans blocage : le Bluetooth reste servi)
enum EtatHome { H_RIEN, H_DEGAGE_X, H_CHERCHE_X, H_RECUL_X, H_LENT_X, H_FIN_X,
                H_DEGAGE_Y, H_CHERCHE_Y, H_RECUL_Y, H_LENT_Y, H_FIN_Y, H_RANGE };
static EtatHome etatHome = H_RIEN;

static void dire(const String &ligne);

static void arreterTout() {
  mvActif = false;
  delayMicroseconds(60);
  REG_WRITE(GPIO_OUT_W1TC_REG, (1UL << BROCHE_STEP_A) | (1UL << BROCHE_STEP_B));
  mouvementAbandonne();
  // pendant le rangement en a1 les pas sont déjà comptés : l'origine reste valable
  if (etatHome == H_RANGE) etatHome = H_RIEN;
  else if (etatHome != H_RIEN) { etatHome = H_RIEN; origineFaite = false; }
}

static void echecHome(const String &raison) {
  arreterTout();
  origineFaite = false;
  ledEchecDebut = millis() | 1;
  dire("ERR HOME " + raison);
}

static void lancerHome() {
  arreterTout();
  origineFaite = false;
  if (fdcX()) { etatHome = H_DEGAGE_X; trajetMm(5, 0, 10, false); }
  else { etatHome = H_CHERCHE_X; trajetMm(-COURSE_RECHERCHE_X, 0, V_RECHERCHE, true); }
}

static void suiteHome() {
  if (etatHome == H_RIEN || mvActif) return;
  switch (etatHome) {
    case H_DEGAGE_X:
      if (fdcX()) return echecHome("X- reste appuye");
      etatHome = H_CHERCHE_X; trajetMm(-COURSE_RECHERCHE_X, 0, V_RECHERCHE, true); break;
    case H_CHERCHE_X:
      if (!mvArretFdc) return echecHome("X- non trouve");
      etatHome = H_RECUL_X; trajetMm(3, 0, 10, false); break;
    case H_RECUL_X:
      if (fdcX()) return echecHome("X- reste appuye apres recul");
      etatHome = H_LENT_X; trajetMm(-6, 0, V_LENTE, true); break;
    case H_LENT_X:
      if (!mvArretFdc) return echecHome("X- non retrouve");
      etatHome = H_FIN_X; trajetMm(1, 0, V_LENTE, false); break;
    case H_FIN_X:
      if (fdcY()) { etatHome = H_DEGAGE_Y; trajetMm(0, 5, 10, false); }
      else { etatHome = H_CHERCHE_Y; trajetMm(0, -COURSE_RECHERCHE_Y, V_RECHERCHE, true); }
      break;
    case H_DEGAGE_Y:
      if (fdcY()) return echecHome("Y- reste appuye");
      etatHome = H_CHERCHE_Y; trajetMm(0, -COURSE_RECHERCHE_Y, V_RECHERCHE, true); break;
    case H_CHERCHE_Y:
      if (!mvArretFdc) return echecHome("Y- non trouve");
      etatHome = H_RECUL_Y; trajetMm(0, 3, 10, false); break;
    case H_RECUL_Y:
      if (fdcY()) return echecHome("Y- reste appuye apres recul");
      etatHome = H_LENT_Y; trajetMm(0, -6, V_LENTE, true); break;
    case H_LENT_Y:
      if (!mvArretFdc) return echecHome("Y- non retrouve");
      etatHome = H_FIN_Y; trajetMm(0, 1, V_LENTE, false); break;
    case H_FIN_Y:
      posA = 0; posB = 0;
      origineFaite = true;
      // 0.2.19 : rangement 3 mm plus loin des micro-interrupteurs sur X et Y (l'origine ne change pas).
      etatHome = H_RANGE; trajetMm(3, 3, 10, false); break;
    case H_RANGE:
      etatHome = H_RIEN;
      dire("OK HOME");
      dire(String("POS ") + String(posX(), 1) + " " + String(posY(), 1));
      break;
    default: break;
  }
}

// ---- LED animées (0.2.5). LED 4 = axe X, LED 5 = axe Y.
//   Pas d'origine : les 2 respirent en orange (3 s).
//   HOME : l'axe recherché respire en vert (1 s), l'axe trouvé reste vert.
//   HOME réussi : vague verte sur les 8 LED, puis LED 4 et 5 en respiration verte lente. HOME raté : 2 pulsations rouges.
//   LED 1, 2, 3, 6, 7, 8 (0.2.6, réparties en 0.2.15) : jauge bleue de l'électroaimant (puissance demandée), la dernière LED allumée
//   en partie selon le reste ; montée et descente fondues.
//   Tous les changements d'état sont fondus. Les valeurs sont calculées en niveaux réels (0..PLAFOND_LED),
//   avec courbe gamma et tramage temporel pour lisser les 26 niveaux permis par le plafond de 10 %.
#define LED_TRAME_MS   5       // 200 images/s
#define LED_FONDU_MS   300.0f  // fondu d'un état à l'autre
#define LED_VAGUE_MS   1400
#define LED_ALERTE_MS  1600
#define LED_STATUT     3       // indice de la 1re LED de statut : LED 4 (X), la suivante est la LED 5 (Y)

// 0 -> 1 -> 0 sur une période, corrigé pour l'oeil (gamma 2,2).
static float souffle(uint32_t ms, uint32_t periode) {
  float x = (1.0f - cosf(2.0f * PI * (float)(ms % periode) / periode)) / 2.0f;
  return powf(x, 2.2f);
}

static void ledAnimer() {
  static uint32_t dernier = 0, debutHome = 0, debutVague = 0;
  static bool enHome = false;
  static float cour[2][3];               // niveaux affichés des LED de statut (4 et 5)
  static float reste[NB_LED][3];         // tramage
  static uint8_t envoye[NB_LED][3];
  static float cm[NB_LED][3];            // niveaux affichés en mode appli (fondus)
  if (!ledPret || redemarrer) return;
  uint32_t t = millis();
  uint32_t dt = t - dernier;
  if (dt < LED_TRAME_MS) return;
  dernier = t;

  // Mise à jour en cours : un point bleu avec traînée parcourt les 8 LED (un tour par seconde).
  if (otaEnCours) {
    uint8_t tour[NB_LED][3] = {};
    float tete = (t % 1000) * NB_LED / 1000.0f;
    for (int i = 0; i < NB_LED; i++) {
      float recul = fmodf(tete - i + NB_LED, (float)NB_LED);  // distance derrière la tête
      float n = PLAFOND_LED * expf(-recul / 1.2f);
      tour[i][1] = (uint8_t)(0.3f * n);
      tour[i][2] = (uint8_t)n;
    }
    memcpy(envoye, tour, sizeof(tour));
    ledTrame(tour);
    return;
  }

  bool home = etatHome != H_RIEN;
  if (home && !enHome) { debutHome = t; debutVague = 0; ledEchecDebut = 0; ledManuel = false; }
  if (!home && enHome && origineFaite) debutVague = t | 1;
  enHome = home;
  if (debutVague && t - debutVague >= LED_VAGUE_MS) debutVague = 0;
  if (ledEchecDebut && t - ledEchecDebut >= LED_ALERTE_MS) ledEchecDebut = 0;

  // Couleur visée des LED de statut 4 et 5 (rouge, vert, bleu de 0 à 1).
  float vise[2][3] = {{0, 0, 0}, {0, 0, 0}};
  if (home) {
    float s = souffle(t - debutHome, 1000);
    if (etatHome <= H_FIN_X)      { vise[0][1] = s; }
    else if (etatHome <= H_FIN_Y) { vise[0][1] = 1; vise[1][1] = s; }
    else                          { vise[0][1] = 1; vise[1][1] = 1; }
  } else if (ledEchecDebut) {
    vise[0][0] = vise[1][0] = souffle(t - ledEchecDebut, LED_ALERTE_MS / 2);
  } else if (!connecte) {  // prêt à connecter : pulsation bleue lente (4 s)
    float s = 0.08f + 0.92f * souffle(t, 4000);
    for (int i = 0; i < 2; i++) { vise[i][1] = 0.3f * s; vise[i][2] = s; }
  } else if (!origineFaite) {
    float s = 0.08f + 0.92f * souffle(t, 3000);
    for (int i = 0; i < 2; i++) { vise[i][0] = s; vise[i][1] = 0.38f * s; }
  } else {  // en attente : respiration verte lente (4 s) ; fixe pendant un déplacement
    vise[0][1] = vise[1][1] = moveEnCours ? 1 : 0.08f + 0.92f * souffle(t, 4000);
  }

  float pasMax = PLAFOND_LED * min(dt, (uint32_t)50) / LED_FONDU_MS;
  for (int i = 0; i < 2; i++)
    for (int c = 0; c < 3; c++)
      cour[i][c] += constrain(vise[i][c] * PLAFOND_LED - cour[i][c], -pasMax, pasMax);

  // Jauge de l'électroaimant sur les LED 1, 2, 3 puis 6, 7, 8 : 0 à 6 LED, lissée.
  static float jauge = 0;
  const float nbJauge = NB_LED - 2;
  float pasJauge = nbJauge * min(dt, (uint32_t)50) / 400.0f;
  jauge += constrain(magPuissance / 100.0f * nbJauge - jauge, -pasJauge, pasJauge);
  static const float BLEU[3] = {0.0f, 0.3f, 1.0f};

  uint8_t val[NB_LED][3];
  float tete = debutVague ? -2.0f + (NB_LED + 3.0f) * (t - debutVague) / LED_VAGUE_MS : 0;
  for (int i = 0; i < NB_LED; i++) {
    bool statut = i == LED_STATUT || i == LED_STATUT + 1;
    for (int c = 0; c < 3; c++) {
      float n;
      if (debutVague && !ledManuel) {
        n = c == 1 ? PLAFOND_LED * expf(-(i - tete) * (i - tete) / 1.5f) : 0;
        if (statut) cour[i - LED_STATUT][c] = n;
      } else if (statut && !ledManuel) {
        n = cour[i - LED_STATUT][c];
      } else if (!ledManuel) {
        int rang = i < LED_STATUT ? i : i - 2;  // la jauge saute les 2 LED de statut
        float f = constrain(jauge - rang, 0.0f, 1.0f);
        n = PLAFOND_LED * powf(f, 2.2f) * BLEU[c];
      } else {
        // Mode appli : couleur demandée, éventuellement pulsée, avec fondu entre deux états.
        float cible = (uint16_t)couleurs[i][c] * PLAFOND_LED / 255.0f;
        if (periodeLed[i]) cible *= 0.1f + 0.9f * souffle(t, periodeLed[i]);
        cm[i][c] += constrain(cible - cm[i][c], -pasMax, pasMax);
        n = cm[i][c];
      }
      if (!ledManuel) cm[i][c] = n;  // le fondu repart du niveau affiché quand l'appli reprend la main
      if (n < 0.5f)      { n = 0; reste[i][c] = 0; }
      else if (n < 1.0f) { n = 1; }
      reste[i][c] += n;
      int v = (int)reste[i][c];
      reste[i][c] -= v;
      val[i][c] = v > PLAFOND_LED ? PLAFOND_LED : v;
    }
  }
  if (memcmp(val, envoye, sizeof(val)) != 0) {
    memcpy(envoye, val, sizeof(val));
    ledTrame(val);
  }
}

static void suiteMouvement() {
  suiteHome();
  if (etatHome != H_RIEN) return;
  suiteMove();
}

static void chargerReglages() {
  reglages.begin("echecs", false);
  origX = reglages.getFloat("ox", origX);
  origY = reglages.getFloat("oy", origY);
  limXmin = reglages.getFloat("xmin", limXmin);
  limXmax = reglages.getFloat("xmax", limXmax);
  limYmin = reglages.getFloat("ymin", limYmin);
  limYmax = reglages.getFloat("ymax", limYmax);
}

static void demarrerMinuterie() {
  minuterie = timerBegin(1000000);           // 1 MHz
  timerAttachInterrupt(minuterie, &tic);
  timerAlarm(minuterie, 1000000 / F_TIC, true, 0);  // 25 µs
}

static void otaAnnuler(const char *raison) {
  if (otaEnCours) Update.abort();
  otaEnCours = false;
  size_t taille = 0;
  void *element;
  while ((element = xRingbufferReceiveUpTo(tamponOta, &taille, 0, 4096)) != nullptr) {
    vRingbufferReturnItem(tamponOta, element);
  }
  if (raison != nullptr) dire(String("ERR OTA ") + raison);
}

static void traiterOrdre(String ordre) {
  ordre.trim();
  if (ordre.length() == 0) return;
  journal.print(">> ");
  journal.println(ordre);

  int espace = ordre.indexOf(' ');
  String mot = espace < 0 ? ordre : ordre.substring(0, espace);
  String reste = espace < 0 ? String("") : ordre.substring(espace + 1);
  mot.toUpperCase();

  if (mot == "PING") {
    dire("PONG " + reste);
  } else if (mot == "ID?") {
    dire(String("ID ECHECS ") + VERSION + " " + __DATE__ + " " + __TIME__);
  } else if (mot == "CASES?") {
    dire(String("CASES ") + casesHex(casesStables));
  } else if (mot == "FDC?") {
    int x = digitalRead(BROCHE_FDC_X) == FDC_DECLENCHE ? 1 : 0;
    int y = digitalRead(BROCHE_FDC_Y) == FDC_DECLENCHE ? 1 : 0;
    dire(String("FDC ") + x + " " + y);
  } else if (mot == "BRUT?") {
    dire(String("BRUT ") + digitalRead(BROCHE_FDC_X) + " " + digitalRead(BROCHE_FDC_Y));
  } else if (mot == "SORTIE") {
    reste.trim();
    int e2 = reste.indexOf(' ');
    String nom = e2 < 0 ? reste : reste.substring(0, e2);
    nom.toUpperCase();
    int v = e2 < 0 ? -1 : reste.substring(e2 + 1).toInt();
    if (v != 0 && v != 1) { dire("ERR SORTIE <STEPA|STEPB|DIRA|DIRB|TOUT> 0|1"); return; }
    bool trouvee = false;
    for (int i = 0; i < 4; i++) {
      if (nom == "TOUT" || nom == NOMS_SORTIES[i]) { digitalWrite(SORTIES[i], v); trouvee = true; }
    }
    if (!trouvee) { dire("ERR SORTIE nom inconnu " + nom); return; }
    dire("OK SORTIE " + nom + " " + v);
  } else if (mot == "SORTIES?") {
    String l = "SORTIES";
    for (int i = 0; i < 4; i++) l += String(" ") + digitalRead(SORTIES[i]);
    dire(l);
  } else if (mot == "HOME") {
    lancerHome();
  } else if (mot == "MOVE") {
    reste.trim();
    float v3[5] = {0, 0, 90, 0, 0};  // x, y, vitesse de pointe, vitesse de sortie (0 = arrêt), accélération (0 = défaut)
    int nv = 0;
    String a = reste;
    while (a.length() > 0 && nv < 5) {
      int e = a.indexOf(' ');
      v3[nv++] = (e < 0 ? a : a.substring(0, e)).toFloat();
      a = e < 0 ? String("") : a.substring(e + 1);
      a.trim();
    }
    if (nv < 2) { dire("ERR MOVE x y [v [vs [a]]]"); return; }
    if (!origineFaite || etatHome != H_RIEN) { dire("ERR HOME requis avant MOVE"); return; }
    if (v3[0] < limXmin - 0.05f || v3[0] > limXmax + 0.05f || v3[1] < limYmin - 0.05f || v3[1] > limYmax + 0.05f) {
      dire("ERR hors course"); return;
    }
    if (fileNb >= 16) { dire("ERR MOVE file pleine"); return; }
    file[(fileDebut + fileNb) % 16] = Cible{v3[0], v3[1], v3[2] > 0 ? v3[2] : 90, v3[3] > 0 ? v3[3] : 0, v3[4] > 0 ? v3[4] : 0};
    fileNb++;
  } else if (mot == "STOP") {
    arreterTout();
    magAppliquer(0);
    dire("OK STOP");
    dire(String("POS ") + String(posX(), 1) + " " + String(posY(), 1));
  } else if (mot == "POS?") {
    dire(String("POS ") + String(posX(), 1) + " " + String(posY(), 1));
  } else if (mot == "MAG") {
    reste.trim();
    magAppliquer(reste.toInt());
    dire(String("OK MAG ") + magPuissance);
  } else if (mot == "COURSE?") {
    dire(String("COURSE ") + String(limXmin, 1) + " " + String(limXmax, 1) + " " + String(limYmin, 1) + " " + String(limYmax, 1));
  } else if (mot == "COURSE") {
    float c[4]; int nv = 0; String a = reste; a.trim();
    while (a.length() > 0 && nv < 4) { int e = a.indexOf(' '); c[nv++] = (e < 0 ? a : a.substring(0, e)).toFloat(); a = e < 0 ? String("") : a.substring(e + 1); a.trim(); }
    if (nv != 4 || c[0] >= c[1] || c[2] >= c[3]) { dire("ERR COURSE xmin xmax ymin ymax"); return; }
    limXmin = c[0]; limXmax = c[1]; limYmin = c[2]; limYmax = c[3];
    reglages.putFloat("xmin", limXmin); reglages.putFloat("xmax", limXmax);
    reglages.putFloat("ymin", limYmin); reglages.putFloat("ymax", limYmax);
    dire(String("OK COURSE ") + String(limXmin, 1) + " " + String(limXmax, 1) + " " + String(limYmin, 1) + " " + String(limYmax, 1));
  } else if (mot == "ORIGINE?") {
    dire(String("ORIGINE ") + String(origX, 1) + " " + String(origY, 1));
  } else if (mot == "ORIGINE") {
    reste.trim(); int e = reste.indexOf(' ');
    if (e < 0) { dire("ERR ORIGINE x y"); return; }
    origX = reste.substring(0, e).toFloat(); origY = reste.substring(e + 1).toFloat();
    reglages.putFloat("ox", origX); reglages.putFloat("oy", origY);
    origineFaite = false;
    dire(String("OK ORIGINE ") + String(origX, 1) + " " + String(origY, 1));
  } else if (mot == "COINS?") {
    dire(String("COINS ") + reglages.getString("coins", "AUCUN"));
  } else if (mot == "COINS") {
    reste.trim();
    int nv = reste.length() == 0 ? 0 : 1;
    for (unsigned int i = 0; i < reste.length(); i++) if (reste[i] == ' ') nv++;
    if (nv != 8 || reste.length() > 100) { dire("ERR COINS a1x a1y h1x h1y a8x a8y h8x h8y"); return; }
    if (reglages.putString("coins", reste) == 0) { dire("ERR COINS non memorise"); return; }
    dire("OK COINS");
  } else if (mot == "PAS") {
    if (mvActif || etatHome != H_RIEN || moveEnCours) { dire("ERR PAS occupe (trajet en cours)"); return; }
    origineFaite = false;
    reste.trim();
    int e2 = reste.indexOf(' ');
    String axe = e2 < 0 ? reste : reste.substring(0, e2);
    axe.toUpperCase();
    String args = e2 < 0 ? String("") : reste.substring(e2 + 1);
    args.trim();
    int e3 = args.indexOf(' ');
    long n = (e3 < 0 ? args : args.substring(0, e3)).toInt();
    long us = e3 < 0 ? 500 : args.substring(e3 + 1).toInt();
    int broche = axe == "A" ? BROCHE_STEP_A : (axe == "B" ? BROCHE_STEP_B : -1);
    int brocheDir = axe == "A" ? BROCHE_DIR_A : BROCHE_DIR_B;
    long nAbs = n < 0 ? -n : n;
    if (broche < 0 || nAbs == 0 || nAbs > 20000 || us < 50 || us > 100000) {
      dire("ERR PAS A|B <±1..20000> [50..100000 µs]");
      return;
    }
    digitalWrite(brocheDir, n > 0 ? HIGH : LOW);
    delayMicroseconds(5);  // DRV8825 : DIR stable 650 ns avant le front de STEP
    n = nAbs;
    for (long i = 0; i < n; i++) {
      digitalWrite(broche, HIGH);
      delayMicroseconds(us);
      digitalWrite(broche, LOW);
      delayMicroseconds(us);
      if ((i & 255) == 0) yield();
    }
    dire("OK PAS " + axe + " " + (digitalRead(brocheDir) == HIGH ? n : -n) + " " + us);
  } else if (mot == "LED") {
    long v[4];
    int nv = 0;
    String a = reste;
    a.trim();
    if (a == "STATUT") {
      ledManuel = false;
      dire("OK LED STATUT");
      return;
    }
    while (a.length() > 0 && nv < 5) {
      int e = a.indexOf(' ');
      String t = e < 0 ? a : a.substring(0, e);
      if (nv < 4) v[nv] = t.toInt();
      nv++;
      a = e < 0 ? String("") : a.substring(e + 1);
      a.trim();
    }
    bool bon = nv == 4 && v[0] >= 0 && v[0] <= NB_LED;
    for (int i = 1; bon && i < 4; i++) bon = v[i] >= 0 && v[i] <= 255;
    if (!bon) { dire("ERR LED <0..8> <r> <g> <b> (0..255 ; 0 = toutes)"); return; }
    if (!ledPret) { dire("ERR LED RMT indisponible"); return; }
    for (int i = 0; i < NB_LED; i++) {
      if (v[0] == 0 || v[0] == i + 1) {
        couleurs[i][0] = v[1];
        couleurs[i][1] = v[2];
        couleurs[i][2] = v[3];
        periodeLed[i] = 0;
      }
    }
    ledManuel = true;
    dire(String("OK LED ") + v[0] + " " + v[1] + " " + v[2] + " " + v[3]);
  } else if (mot == "LEDJ") {
    long v[NB_LED * 4];
    int nv = 0;
    String a = reste;
    a.trim();
    while (a.length() > 0 && nv <= NB_LED * 4) {
      int e = a.indexOf(' ');
      String t = e < 0 ? a : a.substring(0, e);
      if (nv < NB_LED * 4) v[nv] = t.toInt();
      nv++;
      a = e < 0 ? String("") : a.substring(e + 1);
      a.trim();
    }
    bool bon = nv == NB_LED * 4;
    for (int i = 0; bon && i < NB_LED; i++) {
      for (int c = 0; c < 3; c++) bon = bon && v[i * 4 + c] >= 0 && v[i * 4 + c] <= 255;
      long p = v[i * 4 + 3];
      bon = bon && (p == 0 || (p >= 400 && p <= 10000));
    }
    if (!bon) { dire("ERR LEDJ 8 x (r g b p) : r,g,b 0..255 ; p = 0 ou 400..10000 ms"); return; }
    if (!ledPret) { dire("ERR LED RMT indisponible"); return; }
    for (int i = 0; i < NB_LED; i++) {
      attenuerCamps(&v[i * 4]);
      for (int c = 0; c < 3; c++) couleurs[i][c] = v[i * 4 + c];
      periodeLed[i] = v[i * 4 + 3];
    }
    ledManuel = true;
    dire("OK LEDJ");
  } else if (mot == "LEDS?") {
    dire(String("LEDS ") + NB_LED + " " + (PLAFOND_LED * 100 / 255));
  } else if (mot == "EN") {
    reste.trim();
    dire("OK EN " + String(reste.toInt() == 1 ? 1 : 0));
  } else if (mot == "OTA") {
    String sous = reste;
    int e2 = sous.indexOf(' ');
    String action = e2 < 0 ? sous : sous.substring(0, e2);
    action.toUpperCase();
    if (action == "BEGIN") {
      String args = sous.substring(e2 + 1);
      int e3 = args.indexOf(' ');
      size_t taille = (size_t)args.substring(0, e3).toInt();
      String md5 = e3 < 0 ? String("") : args.substring(e3 + 1);
      md5.trim();
      otaAnnuler(nullptr);
      magAppliquer(0);
      if (taille == 0 || !Update.begin(taille)) {
        dire(String("ERR OTA debut ") + Update.errorString());
        return;
      }
      if (md5.length() == 32) Update.setMD5(md5.c_str());
      otaEnCours = true;
      otaTotal = taille;
      otaRecu = 0;
      otaDernierAck = 0;
      dire("OK OTA PRET");
    } else if (action == "END") {
      if (!otaEnCours) {
        dire("ERR OTA aucune mise a jour en cours");
      } else if (otaRecu != otaTotal) {
        otaAnnuler("incomplete");
      } else if (!Update.end(true)) {
        otaEnCours = false;
        dire(String("ERR OTA ") + Update.errorString());
      } else {
        otaEnCours = false;
        dire("OK OTA FIN");
        redemarrer = true;
        redemarrerA = millis() + 500;
      }
    } else if (action == "ABORT") {
      otaAnnuler(nullptr);
      dire("OK OTA ANNULE");
    } else {
      dire("ERR OTA BEGIN|END|ABORT");
    }
  } else {
    dire("ERR commande inconnue " + mot);
  }
}

static void arret(const char *quoi, BTStatus s) {
  journal.printf("ERREUR %s : %s\n", quoi, s.toString());
  while (true) delay(1000);
}

void setup() {
  ledDemarrer();  // en premier : éteint les LED allumées au hasard pendant le démarrage ou un téléversement
  journal.printf("\nECHECS firmware %s\n", VERSION);
  for (int i = 0; i < 4; i++) {
    digitalWrite(SORTIES[i], LOW);
    pinMode(SORTIES[i], OUTPUT);
  }
  digitalWrite(BROCHE_MAG, LOW);
  pinMode(BROCHE_MAG, OUTPUT);
  ledcAttach(BROCHE_MAG, MAG_FREQ, 8);
  magAppliquer(0);
  pinMode(BROCHE_FDC_X, INPUT_PULLUP);
  pinMode(BROCHE_FDC_Y, INPUT_PULLUP);
  casesInit();
  chargerReglages();
  demarrerMinuterie();

  tamponOta = xRingbufferCreate(24 * 1024, RINGBUF_TYPE_BYTEBUF);

  BTStatus s = BLE.begin(NOM_BLE);
  if (!s) arret("BLE.begin", s);
  BLE.setMTU(247);

  BLEServer serveur = BLE.createServer();
  if (!serveur) arret("createServer", BTStatus());
  serveur.onConnect([](BLEServer &srv, const BLEConnInfo &conn) {
    connecte = true;
    journal.printf("Appli connectée (MTU %d)\n", conn.getMTU());
  });
  serveur.onDisconnect([](BLEServer &srv, const BLEConnInfo &conn, uint8_t raison) {
    connecte = false;
    deconnexion = true;
    journal.printf("Appli déconnectée (0x%02X)\n", raison);
    srv.startAdvertising();
  });

  BLEService service = serveur.createService(UUID_SERVICE);
  caracTx = service.createCharacteristic(UUID_TX, BLEProperty::Read | BLEProperty::Notify, BLEPermission::ReadOpen);

  BLECharacteristic rx = service.createCharacteristic(
      UUID_RX, BLEProperty::Write | BLEProperty::WriteNR, BLEPermission::WriteOpen);
  rx.onWrite([](BLECharacteristic &c, const BLEConnInfo &conn) {
    size_t n = 0;
    const uint8_t *d = c.getValue(&n);
    if (d == nullptr) return;
    portENTER_CRITICAL(&verrou);
    for (size_t i = 0; i < n; i++) tamponOrdres += (char)d[i];
    portEXIT_CRITICAL(&verrou);
  });

  BLECharacteristic ota = service.createCharacteristic(
      UUID_OTA, BLEProperty::Write | BLEProperty::WriteNR, BLEPermission::WriteOpen);
  ota.onWrite([](BLECharacteristic &c, const BLEConnInfo &conn) {
    size_t n = 0;
    const uint8_t *d = c.getValue(&n);
    if (tamponOta == nullptr || d == nullptr || n == 0) return;
    xRingbufferSend(tamponOta, d, n, pdMS_TO_TICKS(200));
  });

  s = serveur.start();
  if (!s) arret("server.start", s);

  BLEAdvertising annonce = BLE.getAdvertising();
  annonce.addServiceUUID(UUID_SERVICE);
  annonce.setScanResponse(true);
  s = annonce.start();
  if (!s) arret("advertising", s);
  journal.println("Annonce Bluetooth : " NOM_BLE);

  // Firmware démarré : ledAnimer() fait respirer les LED 4 et 5.
}

void loop() {
  // 1. Ordres texte complets.
  String ligne;
  bool trouve = false;
  portENTER_CRITICAL(&verrou);
  int fin = tamponOrdres.indexOf('\n');
  if (fin >= 0) {
    ligne = tamponOrdres.substring(0, fin);
    tamponOrdres.remove(0, fin + 1);
    trouve = true;
  }
  portEXIT_CRITICAL(&verrou);
  if (trouve) traiterOrdre(ligne);

  // 2. Données de mise à jour.
  if (tamponOta != nullptr) {
    size_t taille = 0;
    uint8_t *bloc = (uint8_t *)xRingbufferReceiveUpTo(tamponOta, &taille, 0, 4096);
    if (bloc != nullptr) {
      if (otaEnCours) {
        if (Update.write(bloc, taille) != taille) {
          vRingbufferReturnItem(tamponOta, bloc);
          otaAnnuler(Update.errorString());
          return;
        }
        otaRecu += taille;
        if (otaRecu - otaDernierAck >= 4096 || otaRecu == otaTotal) {
          otaDernierAck = otaRecu;
          dire("OTA ACK " + String((unsigned long)otaRecu));
        }
      }
      vRingbufferReturnItem(tamponOta, bloc);
    }
  }

  // 2 bis. Sans liaison : on relance l'annonce (la relance faite à la déconnexion peut échouer).
  static unsigned long annonceRelancee = 0;
  if (!connecte && !redemarrer && millis() - annonceRelancee >= 3000) {
    annonceRelancee = millis();
    BLE.getAdvertising().start();  // sans effet si l'annonce est déjà en cours
  }

  // 3. Mise à jour interrompue par une déconnexion.
  if (deconnexion) {
    deconnexion = false;
    ledManuel = false;
    if (otaEnCours) otaAnnuler(nullptr);
    arreterTout();  // liaison perdue : moteurs arrêtés
    magAppliquer(0);
  }

  // Électroaimant oublié allumé : coupure.
  if (magPuissance > 0 && millis() - magDepuis >= MAG_DUREE_MAX) {
    magAppliquer(0);
    dire("INFO aimant coupe apres 30 s");
  }

  // 3 bis. Déplacements et prise d'origine.
  suiteMouvement();
  ledAnimer();
  casesSurveiller();

  // 4. Redémarrage sur le nouveau firmware.
  if (redemarrer && (long)(millis() - redemarrerA) >= 0) {
    ESP.restart();
  }
}
