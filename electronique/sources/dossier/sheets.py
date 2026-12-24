"""Feuilles schématiques du dossier de câblage (V1)."""
from svg import S, COL

RED, BLK = COL["P19"], COL["GND"]


# =====================================================================  1. CONNECTIQUE PAR MODULE
def modules():
    s = S(1500, 1000, "Connectique complète par module : plateau, carte de jonction, CNC shield, moteurs, fins de course, entrée 19,5 V, abaisseur 5 V, électroaimant, LED")
    BX, BY, BW, BH = 520, 230, 440, 520
    s.box(BX, BY, BW, BH, "CARTE DE JONCTION", "plaque à pastilles 16 × 28 trous (≈ 41 × 71 mm)")
    s.rect(660, 290, 160, 330, fill="var(--paper)", sw=2)
    s.t(740, 440, "U1 ESP32", 15, "middle", 700)
    s.t(740, 458, "WROOM-32D", 11, "middle", fill="var(--soft)")
    s.t(740, 476, "Bluetooth LE ↔ appli", 11, "middle", fill="var(--soft)")
    jg = [(2, "h", 36), (3, "g", 39), (4, "f", 34), (5, "e", 35), (6, "d", 32), (7, "c", 33), (8, "b", 25), (9, "a", 26),
          (10, "X−", 27), (11, "Y−", 14), (13, "DIR A", 13)]
    jd = [(1, "STEP A", 23), (2, "STEP B", 22), (3, "LED", 1), (5, "rg1", 21), (6, "rg2", 19), (7, "rg3", 18), (8, "rg4", 5),
          (9, "rg5", 17), (10, "rg6", 16), (11, "rg7", 4), (12, "rg8", 2), (13, "DIR B", 15), (14, "GND", "GND"), (15, "3V3", "3V3")]
    yl = lambda ln: 296 + (ln - 1) * 24
    s.t(BX + 4, 280, "JG", 12, weight=700)
    s.t(BX + BW - 4, 280, "JD", 12, "end", 700)
    for ln, n, g in jg:
        s.pin(BX, yl(ln))
        s.t(BX + 10, yl(ln) + 4, f"{ln} · GPIO {g} · {n}", 11)
    for ln, n, g in jd:
        c = COL["LED"] if n == "LED" else "currentColor"
        gt = f"GPIO {g}" if isinstance(g, int) else ""
        s.pin(BX + BW, yl(ln), color=c)
        s.t(BX + BW - 10, yl(ln) + 4, f"{n} · {gt} · {ln}" if gt else f"{n} · {ln}", 11, "end", fill=c)

    def bloc(x, y, w, h, titre, lignes, fill="var(--card)"):
        s.rect(x, y, w, h, fill=fill, sw=2, rx=8)
        s.t(x + w / 2, y + 22, titre, 14, "middle", 700)
        for k, t in enumerate(lignes):
            s.t(x + w / 2, y + 40 + k * 15, t, 11, "middle", fill="var(--soft)")

    bloc(40, 260, 250, 230, "PLATEAU : 64 cases", ["ampoules reed + diodes 1N4148", "nappe « colonnes » (8 fils)", "nappe « rangées » (8 fils)"])
    for k, (ln, n, g) in enumerate(jg[:8]):
        s.line([(290, yl(ln)), (BX, yl(ln))], COL["MAT"], 1.6)
    s.t(405, yl(2) - 10, "colonnes → JG 2 à 9", 11.5, "middle", 700, fill=COL["MAT"])
    s.line([(165, 490), (165, 780), (1010, 780)], COL["MAT"], 5)
    s.line([(1010, 780), (1010, yl(8))], COL["MAT"], 5)
    s.line([(1010, yl(8)), (BX + BW, yl(8))], COL["MAT"], 2)
    s.t(330, 772, "rangées 1 à 8 → JD 5 à 12", 11.5, weight=700, fill=COL["MAT"])
    bloc(520, 30, 440, 100, "8 LED WS2812B", ["D2 en série sur le +, R3 sur les données", "feuille 7"])
    s.line([(BX + BW, yl(3)), (990, yl(3)), (990, 80), (960, 80)], COL["LED"], 2.2)
    s.t(998, 180, "données (TX0)", 11, fill=COL["LED"])
    bloc(1100, 220, 270, 380, "CNC SHIELD V3", ["2 × DRV8825 (1/16)", "Vref 0,35 V · EN – GND posé"])
    fils = [("X.STEP (D2)", yl(1), 1), ("Y.STEP (D3)", yl(2), 2), ("X.DIR (D5)", None, 13), ("Y.DIR (D6)", yl(13), 13),
            ("X+ (D9)", None, 10), ("Y+ (D10)", None, 11), ("GND", yl(14), 14), ("« 5V » ← 3V3", yl(15), 15)]
    for nom, y, ln in fils:
        if y is not None:
            c = BLK if nom == "GND" else (COL["3V3"] if "3V3" in nom else COL["SIG"])
            s.line([(BX + BW, y), (1100, y)], c, 2)
            s.t(1108, y + 4, nom, 11)
    for k, (nom, ln, c, gp) in enumerate((("X+ (D9)", 10, COL["FDC"], "JG 10"), ("Y+ (D10)", 11, COL["FDC"], "JG 11"), ("X.DIR (D5)", 13, COL["SIG"], "JG 13"))):
        y = 660 + k * 26
        x = 498 - k * 14
        s.line([(BX, yl(ln)), (x, yl(ln)), (x, 800 + k * 12), (1060 + k * 12, 800 + k * 12), (1060 + k * 12, 520 + k * 22), (1100, 520 + k * 22)], c, 2)
        s.t(1108, 524 + k * 22, f"{nom} ← {gp}", 11)
    for k, (nom, sub) in enumerate((("moteur A", "embase X · côté joueur"), ("moteur B", "embase Y · côté Noirs"))):
        y = 300 + k * 140
        s.motor(1440, y, nom, "")
        s.t(1440, y + 66, sub, 10, "middle", fill="var(--soft)")
        s.line([(1370, y), (1410, y)], COL["MOT"], 4)
    for k, (nom, sub) in enumerate((("fin de course X−", "sur le chariot"), ("fin de course Y−", "pied avant gauche"))):
        x = 1080 + k * 190
        bloc(x, 80, 170, 80, nom, [sub, "C → G, NO → S"])
        s.line([(x + 85, 160), (x + 85, 220)], COL["FDC"], 2)
    bloc(40, 870, 180, 80, "Bloc Dell", ["19,5 V 4,62 A", "prise J1 bridée"])
    bloc(270, 870, 300, 80, "F1 T4A → S1 → D3 D4 D5", ["≈ −2 V : bus ≈ 17 V"])
    s.line([(220, 910), (270, 910)], RED, 3)
    s.line([(570, 910), (640, 910), (640, BY + BH)], RED, 3)
    s.t(330, 975, "J2 (≈ 17 V) → carte et shield", 11.5, weight=700, fill=RED)
    s.line([(640, 908), (640, 960), (750, 960), (750, 940), (1240, 940), (1240, 600)], RED, 3)
    s.t(1250, 760, "VMOT du shield", 11)
    bloc(740, 830, 200, 80, "MP1584EN", ["17 V → 5 V fixe", "ESP32 (VIN) et LED"])
    s.line([(790, BY + BH), (790, 830)], RED, 2.4)
    s.line([(890, BY + BH), (890, 830)], COL["P5"], 2.4)
    s.t(782, 795, "IN", 10, "end", fill="var(--soft)")
    s.t(898, 795, "OUT 5 V", 10, fill="var(--soft)")
    bloc(1010, 850, 190, 80, "Électroaimant", ["P25/20 12 V sur le chariot", "bornier J6"])
    s.line([(940, BY + BH), (970, BY + BH), (970, 890), (1010, 890)], COL["DRN"], 2.4)
    s.t(40, 985, "Pas de point au croisement = pas de liaison.", 11, fill="var(--soft)")
    return s.svg()


# =====================================================================  3. ALIMENTATION ET MASSES
def alim():
    s = S(1500, 800, "Distribution de l'alimentation et des masses en étoile, avec les courants de chaque branche")
    s.box(30, 120, 150, 70, "PS1 bloc Dell", "19,5 V 4,62 A")
    s.box(30, 230, 150, 70, "J1 fiche Dell", "broche centrale isolée")
    s.line([(105, 190), (105, 230)], "currentColor", 3)
    s.line([(180, 250), (230, 250)], RED, 3)
    s.fuse(230, 300, 250, "F1 T 4 A")
    s.line([(248, 250), (230, 250)], RED, 3)
    s.line([(282, 250), (320, 250)], RED, 3)
    s.switch(320, 370, 250, "S1")
    s.line([(370, 250), (440, 250), (440, 236)], RED, 3)
    for k in range(3):
        s.diode(440, 236 - k * 28, 208 - k * 28, "", up=True, size=8)
    s.line([(440, 152), (440, 150)], RED, 3)
    s.t(454, 214, "D3, D4, D5", 11, weight=700)
    s.t(454, 229, "≈ −2 V, anti-inversion", 10, fill="var(--soft)")
    s.line([(180, 285), (230, 285), (230, 640), (440, 640)], BLK, 3.4)
    s.dot(440, 150, RED, 7)
    s.t(452, 136, "J2 +  (vis d'entrée, ≈ 17 V)", 12, weight=700, fill=RED)
    s.line([(440, 150), (700, 150)], RED, 3)
    SX0, SY0 = 440, 640
    s.dot(SX0, SY0, BLK, 8)
    s.t(SX0 - 14, SY0 + 30, "J2 − : POINT ÉTOILE", 13, "start", 700)
    s.t(SX0 - 14, SY0 + 46, "toutes les masses y reviennent", 11, fill="var(--soft)")
    x = 560
    s.dot(x, 150, RED)
    s.line([(x, 150), (x, 300)], RED, 3)
    s.box(x - 60, 300, 140, 110, "U5 CNC shield", "")
    s.t(x - 50, 340, "VMOT : U2, U3", 10.5)
    s.t(x - 50, 358, "C d'origine 100 µF", 10.5)
    s.t(x - 50, 374, "35 V (vérifié)", 10.5, fill="var(--soft)")
    s.t(x - 50, 396, "moteurs A et B", 10.5)
    s.line([(x, 410), (x, 600), (SX0 + 40, 600), (SX0 + 40, SY0), (SX0, SY0)], BLK, 3.4)
    s.t(x + 8, 250, "fils 0,75 mm²", 11, weight=600)
    s.t(x + 8, 266, "≤ 1,2 A crête", 11, fill="var(--soft)")
    s.t(x - 8, 520, "retour moteurs", 11, "end", 600)
    s.t(x - 8, 536, "direct à J2 −", 11, "end", fill="var(--soft)")
    cx0 = 700
    s.rect(cx0 - 40, 190, 790, 500, dash="7 5", sw=1.6, fill="none", rx=10)
    s.t(cx0 + 14, 212, "CARTE DE JONCTION : bus ≈ +17 V (ligne 25) et bus de masse (bord, ligne 28)", 12.5, weight=700)
    s.dot(cx0, 150, RED)
    s.line([(cx0, 150), (cx0, 250), (1400, 250)], RED, 3)
    s.t(cx0 + 8, 242, "≤ 0,6 A", 10.5, fill="var(--soft)")
    s.line([(cx0 - 20, 640), (1400, 640)], BLK, 3.4)
    s.line([(SX0, SY0), (cx0 - 20, 640)], BLK, 3.4)
    s.t(cx0 - 10, 662, "bus de masse de la carte, relié à J2 − par sa broche", 11, fill="var(--soft)")
    x = 760
    s.dot(x, 250, RED)
    s.cap(x, 250, 640, "C1 330 µF 25 V")
    s.dot(x, 640, BLK)
    x = 900
    s.dot(x, 250, RED)
    s.line([(x, 250), (x, 330)], RED, 2.6)
    s.box(x - 40, 330, 150, 80, "U4 MP1584EN", "")
    s.t(x - 30, 362, "17 V → 5 V fixe", 10)
    s.t(x - 30, 377, "OUT+ → VIN", 10)
    s.t(x - 30, 392, "OUT+ → D2 → LED", 10)
    s.line([(x, 410), (x, 640)], BLK, 2.6)
    s.dot(x, 640, BLK)
    s.t(x + 6, 300, "≈ 0,15 A", 10.5, fill="var(--soft)")
    s.line([(x + 110, 370), (1110, 370)], COL["P5"], 2.6)
    s.t(1058, 362, "+5 V", 11, "middle", 700, fill=COL["P5"])
    xl = 1030
    s.line([(x + 110, 398), (xl, 398), (xl, 430)], COL["P5"], 2)
    s.diode(xl, 430, 482, "")
    s.t(xl - 12, 460, "D2", 11, "end", 700)
    s.t(xl - 12, 474, "1N4148", 9.5, "end", fill="var(--soft)")
    s.line([(xl, 482), (xl, 500)], COL["P5"], 1.8)
    s.rect(xl - 38, 500, 76, 44, fill="var(--paper)", sw=1.8, rx=6, stroke=COL["LED"])
    s.t(xl, 518, "8 LED", 10.5, "middle", 700)
    s.t(xl, 534, "ruban", 9.5, "middle", fill="var(--soft)")
    s.line([(xl, 544), (xl, 566), (960, 566), (960, 410)], BLK, 2)
    s.t(966, 584, "masse des LED : OUT− du MP1584", 9.5, fill="var(--soft)")
    s.t(966, 599, "≈ 50 mA au plus", 9.5, fill="var(--soft)")
    s.t(xl - 44, 496, "≈ 4,2 V", 9.5, "end", fill=COL["P5"])
    x5 = 1090
    s.dot(x5, 370, COL["P5"])
    s.cap(x5, 370, 640, "C2 100 µF")
    s.dot(x5, 640, BLK)
    s.box(1110, 330, 160, 90, "U1 ESP32", "VIN ← +5 V")
    s.t(1120, 388, "3,3 V → tirages,", 10.5, fill=COL["3V3"])
    s.t(1120, 404, "rail « 5V » du shield", 10.5, fill=COL["3V3"])
    s.line([(1180, 420), (1180, 640)], BLK, 2.6)
    s.dot(1180, 640, BLK)
    s.t(1188, 460, "≤ 0,5 A sous 5 V", 10.5, fill="var(--soft)")
    x = 1380
    s.dot(x, 250, RED)
    s.line([(x, 250), (x, 300)], RED, 2.6)
    s.coil(x, 300, 400, "L1 (J6)")
    s.line([(x, 400), (x, 450)], COL["DRN"], 2.4)
    s.line([(x, 280), (1340, 280), (1340, 330)], RED, 1.6)
    s.diode(1340, 330, 420, "", up=True)
    s.t(1322, 380, "D1", 11, "end", 600)
    s.line([(1340, 420), (1340, 440), (x, 440)], COL["DRN"], 1.6)
    s.dot(x, 440, COL["DRN"])
    s.mosfet(x - 14, 484, "Q1")
    s.line([(x, 518), (x, 640)], BLK, 2.6)
    s.dot(x, 640, BLK)
    s.t(x - 50, 488, "grille", 10, "end", fill=COL["GATE"])
    s.t(1408, 590, "≈ 0,25 A moy.", 10.5, fill="var(--soft)")
    s.line([(1180, 600), (1250, 600), (1250, 740), (620, 740), (620, 380), (580, 380)], BLK, 1.6, "6 4")
    s.t(940, 732, "masse de référence STEP / DIR : JD 14 → GND du shield (quelques mA)", 11, "middle", fill="var(--soft)")
    s.t(30, 790, "Le courant des moteurs ne traverse pas la carte : il va de J2 au shield par ses propres fils. Le bus de la carte ne porte que l'abaisseur et l'électroaimant ; les LED sont alimentées par la sortie 5 V de l'abaisseur, à travers D2.", 11.5, fill="var(--soft)")
    return s.svg()


# =====================================================================  4. MOTEURS ET FINS DE COURSE
def moteurs():
    s = S(1500, 660, "Commande des moteurs pas à pas A et B et des fins de course par le CNC shield")
    s.box(30, 40, 230, 440, "U1 ESP32", "")
    g = [("GPIO 23", "STEP A", "JD 1", "X.STEP (D2)", COL["SIG"]), ("GPIO 22", "STEP B", "JD 2", "Y.STEP (D3)", COL["SIG"]),
         ("GPIO 13", "DIR A", "JG 13", "X.DIR (D5)", COL["SIG"]), ("GPIO 15", "DIR B", "JD 13", "Y.DIR (D6)", COL["SIG"]),
         ("GPIO 27", "X−", "JG 10", "X+ (D9)", COL["FDC"]), ("GPIO 14", "Y−", "JG 11", "Y+ (D10)", COL["FDC"]),
         ("GND", "GND", "JD 14", "GND", BLK), ("3V3", "3,3 V", "JD 15", "« 5V » du shield", COL["3V3"])]
    for k, (gp, fn, jn, sh, c) in enumerate(g):
        y = 90 + k * 50
        s.t(248, y + 4, gp, 12, "end", 600)
        s.pin(260, y, color=c)
        s.line([(260, y), (480, y)], c, 2.2)
        s.t(370, y - 7, f"{jn} · {fn}", 11, "middle", 600, fill=c)
        s.pin(480, y, color=c)
        s.t(492, y + 4, sh, 12)
    s.box(480, 40, 380, 440, "", "")
    s.t(850, 62, "CNC SHIELD V3", 14, "end", 700)
    for k, (nm, y0, emb, mot, cote) in enumerate((("DRV8825 « X »", 80, "embase X", "moteur A", "côté joueur"), ("DRV8825 « Y »", 260, "embase Y", "moteur B", "côté Noirs"))):
        s.rect(670, y0, 170, 120, fill="var(--paper)", sw=1.8)
        s.t(755, y0 + 30, nm, 13, "middle", 700)
        s.t(755, y0 + 55, "1/16 de pas (M2)", 11, "middle")
        s.t(755, y0 + 75, "Vref 0,35 V", 11, "middle")
        s.t(755, y0 + 100, emb, 11, "middle", fill="var(--soft)")
        s.line([(840, y0 + 60), (1010, y0 + 60)], COL["MOT"], 5)
        s.motor(1045, y0 + 60, mot, cote)
    s.t(1140, 100, "Les 2 moteurs sont fixes,", 14, weight=700)
    s.t(1140, 120, "à gauche du joueur.", 14, weight=700)
    for k, t in enumerate(["Même sens : le chariot glisse sur la poutre", "(rangées).", "Sens contraires : la poutre avance", "(colonnes).",
                           "Un seul moteur : déplacement en biais.", "", "Embases 4 broches : 2B 2A 1A 1B."]):
        s.t(1140, 150 + k * 19, t, 12)
    for k, (n, sp, txt) in enumerate((("X−", "D9", "micro-rupteur sur le chariot"), ("Y−", "D10", "micro-rupteur sur le pied avant gauche"))):
        y = 540 + k * 60
        s.t(590, y + 4, f"embase {n} du shield : S ({sp})", 12, "end")
        s.pin(600, y, color=COL["FDC"])
        s.line([(600, y), (720, y)], COL["FDC"], 2)
        s.switch_no(720, 780, y)
        s.line([(780, y), (830, y)], BLK, 2)
        s.gnd(830, y - 2)
        s.t(870, y + 4, f"{txt} : NO → S, C → masse, NC libre", 12)
    s.t(30, 540, "Tirage interne à l'ESP32.", 12, weight=700)
    s.t(30, 560, "Repos = 1 (contact ouvert),", 12)
    s.t(30, 578, "levier appuyé = 0.", 12)
    s.t(30, 602, "Un fil coupé se lit « repos » :", 12, fill="var(--soft)")
    s.t(30, 620, "le firmware limite la course de HOME.", 12, fill="var(--soft)")
    return s.svg()


# =====================================================================  5. ÉLECTROAIMANT
def aimant():
    s = S(1000, 380, "Commande de l'électroaimant L1 par Q1 en PWM 20 kHz plafonnée à 68 %")
    s.box(30, 130, 130, 70, "U1 ESP32", "GPIO 12")
    s.line([(160, 170), (210, 170)], COL["GATE"], 2)
    s.res(210, 170, 300, 170, "R1 220 Ω")
    s.line([(300, 170), (420, 170)], COL["GATE"], 2)
    s.dot(360, 170, COL["GATE"])
    s.res(360, 170, 360, 290, "R2 10 kΩ")
    s.gnd(360, 290)
    s.mosfet(450, 170, "Q1 IRLZ44N")
    s.line([(464, 204), (464, 290)], BLK, 2)
    s.gnd(464, 290)
    s.line([(464, 136), (464, 110), (560, 110)], COL["DRN"], 2.2)
    s.dot(560, 110, COL["DRN"])
    s.coil(560, 40, 110, "")
    s.t(500, 60, "L1", 12, "end", 700)
    s.t(500, 76, "J6 L1− / L1+", 10, "end", fill="var(--soft)")
    s.line([(560, 110), (640, 110)], COL["DRN"], 1.8)
    s.diode(640, 40, 110, "D1 SB5100", up=True)
    s.line([(560, 40), (560, 26), (640, 26), (640, 40)], RED, 1.8)
    s.line([(640, 26), (780, 26)], RED, 2.4)
    s.dot(640, 26, RED)
    s.t(790, 30, "≈ +17 V (bus, après D3 à D5)", 12, weight=700, fill=RED)
    s.dot(740, 26, RED)
    s.cap(740, 26, 290, "C1 330 µF 25 V")
    s.gnd(740, 290)
    s.t(30, 340, "GPIO 12 doit être à 0 au démarrage de l'ESP32 (broche de configuration) : R2 l'assure.", 11.5, fill="var(--soft)")
    s.t(30, 358, "Rapport cyclique = demande × 12 / 17,6 (68 % au plus), plafonné dans le firmware. D1 : bague (cathode) côté + du bus.", 11.5, fill="var(--soft)")
    return s.svg()


# =====================================================================  6. MATRICE
def matrice():
    s = S(1300, 840, "Matrice des 64 détecteurs : ampoules reed et diodes, colonnes a à h en entrée, rangées 1 à 8 en sortie")
    X0, Y0, DX, DY = 250, 150, 92, 78
    cols = [("a", 26, "JG 9", "R37"), ("b", 25, "JG 8", "R36"), ("c", 33, "JG 7", "R35"), ("d", 32, "JG 6", "R34"),
            ("e", 35, "JG 5", "R33"), ("f", 34, "JG 4", "R32"), ("g", 39, "JG 3", "R31"), ("h", 36, "JG 2", "R30")]
    rows = [(1, 21, "JD 5"), (2, 19, "JD 6"), (3, 18, "JD 7"), (4, 5, "JD 8"), (5, 17, "JD 9"), (6, 16, "JD 10"), (7, 4, "JD 11"), (8, 2, "JD 12")]
    s.line([(X0 - 30, 48), (X0 + 7 * DX + 40, 48)], COL["3V3"], 2)
    s.t(X0 - 36, 52, "3,3 V", 11, "end", 700, fill=COL["3V3"])
    for i, (c, g, cn, ext) in enumerate(cols):
        x = X0 + i * DX
        s.res(x, 48, x, 112, f"{ext} 10 kΩ")
        s.dot(x, 48, COL["3V3"])
        s.line([(x, 112), (x, Y0 + 7 * DY + 30)], COL["MAT"], 1.8)
        s.dot(x, 118, COL["MAT"], 3)
        s.t(x + 6, 128, f"{c}", 14, weight=700)
        s.t(x + 6, 142, f"GPIO {g} · {cn}", 9.5, fill="var(--soft)")
    for j, (rn, g, cn) in enumerate(rows):
        y = Y0 + 34 + j * DY
        s.line([(X0 - 90, y), (X0 + 7 * DX + 70, y)], COL["MAT"], 1.8)
        s.t(X0 - 96, y + 4, f"rangée {rn}", 12, "end", 700)
        s.t(X0 - 96, y + 18, f"GPIO {g} · {cn}", 9.5, "end", fill="var(--soft)")
        for i in range(8):
            x = X0 + i * DX
            yn = y - 34
            s.dot(x, yn, COL["MAT"], 2.6)
            s.reed(x, x + 46, yn, 0.8)
            s.line([(x + 46, yn), (x + 50, yn)], "currentColor", 1.3)
            s.diode(x + 50, yn, y, "", size=6)
            s.dot(x + 50, y, COL["MAT"], 2.6)
            if i == 0 and j == 0:
                s.t(x + 23, yn + 18, "RS a1", 9.5, "middle", 600)
                s.t(x + 58, yn + 22, "DS a1", 9.5, "start", 600)
    s.t(X0 - 90, Y0 + 7 * DY + 70, "case xn : colonne x → ampoule RS xn → diode DS xn 1N4148 (anode côté ampoule, cathode côté rangée) → rangée n", 11, fill="var(--soft)")
    xL = X0 + 7 * DX + 90
    s.t(xL, 260, "Lecture", 13, weight=700)
    for k, txt in enumerate(["L'ESP32 tire UNE rangée à 0,",
                             "les 7 autres restent en haute",
                             "impédance (drain ouvert).",
                             "Une colonne lue à 0 = case",
                             "occupée (l'aimant de la pièce",
                             "ferme l'ampoule).",
                             "8 rangées ≈ 2 ms, toutes les",
                             "50 ms, anti-rebond sur 3 lectures.",
                             "Les diodes empêchent les cases",
                             "fantômes avec 32 pièces posées.",
                             "La case sous l'électroaimant est",
                             "ignorée pendant un déplacement."]):
        s.t(xL, 282 + k * 17, txt, 11)
    return s.svg()


# =====================================================================  7. LED
def leds():
    s = S(1300, 520, "8 LED WS2812B en chaîne sur GPIO 1, alimentées par le MP1584 à travers D2")
    led_pin = ("GPIO 1 (TX0)", "JD 3")
    s.box(20, 110, 150, 70, "U1 ESP32", led_pin[0])
    s.line([(170, 150), (200, 150)], COL["LED"], 2.2)
    s.t(185, 140, led_pin[1], 10.5, "middle", 700)
    s.res(200, 150, 270, 150, "R3 330 Ω", COL["LED"])
    for i in range(8):
        x = 290 + i * 122
        s.line([(x - 20, 150), (x, 150)], COL["LED"], 2)
        s.led(x, 110, 102, 80, f"LED {i + 1}")
        s.line([(x + 51, 60), (x + 51, 110)], COL["P5"], 2)
        s.line([(x + 51, 190), (x + 51, 240)], BLK, 2)
    s.t(20, 52, "OUT+ du MP1584 (5 V)", 12, weight=700, fill=COL["P5"])
    s.line([(20, 60), (180, 60)], COL["P5"], 2.2)
    s.diode_h(180, 250, 60, "D2", size=8)
    s.line([(250, 60), (1195, 60)], COL["P5"], 2.2)
    s.t(268, 52, "≈ 4,2 V", 11, fill=COL["P5"])
    s.t(20, 232, "OUT− du MP1584 (masse)", 12, weight=700)
    s.line([(20, 240), (1195, 240)], BLK, 2.2)
    notes = [
        ("D2", "Diode 1N4148 (ou 1N4007) obligatoire sur le + : sous 5 V, le signal en 3,3 V de l'ESP32 est mal lu par le ruban. Bague côté LED."),
        ("R3", "330 Ω côté LED sur les données (conseillée)."),
        ("Ordre", "LED 1 côté joueur (Blancs), LED 8 côté Noirs. Ordre des couleurs du ruban : G, R, B."),
        ("Courant", "Luminosité plafonnée à 10 % par le firmware : environ 50 mA au plus pour les 8 LED."),
        ("Firmware", "GPIO 1 piloté par le périphérique RMT ; le port série (TX0) n'est jamais ouvert."),
    ]
    for k, (h, t) in enumerate(notes):
        s.t(20, 300 + k * 36, h, 13, weight=700)
        s.t(120, 300 + k * 36, t, 13)
    return s.svg()
