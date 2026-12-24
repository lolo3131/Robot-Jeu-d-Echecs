#!/usr/bin/env python3
"""Schéma de câblage des 64 cases (ampoules reed + diodes 1N4148). Vue du plateau : rangée 8 en haut, files a..h de gauche à droite."""
import matplotlib; matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import Rectangle, Polygon, Circle, FancyArrowPatch, Arc
from matplotlib.backends.backend_pdf import PdfPages
import numpy as np

COLS = "abcdefgh"
GC = [26, 25, 33, 32, 35, 34, 39, 36]          # files a..h
GR = [21, 19, 18, 5, 17, 16, 4, 2]          # rangées 1..8
CC, CR, CD, CG = "#1f5fa8", "#b5351c", "#222222", "#2e7d32"   # colonne, rangée, composants, vert

def page(w=16.5, h=11.7):
    fig = plt.figure(figsize=(w, h)); ax = fig.add_axes([0.02, 0.03, 0.96, 0.92])
    ax.set_aspect("equal"); ax.axis("off"); return fig, ax

def reed(ax, x0, x1, y, lw=1.6, col=CD, h=7):
    """ampoule reed horizontale : fils + corps de verre + lames"""
    L = x1 - x0; a, b = x0 + L * .2, x1 - L * .2
    ax.plot([x0, a], [y, y], color=col, lw=lw); ax.plot([b, x1], [y, y], color=col, lw=lw)
    ax.add_patch(Rectangle((a, y - h / 2), b - a, h, fill=False, ec=col, lw=lw * .8))
    ax.plot([a + 1, a + (b - a) * .55], [y, y], color=col, lw=lw)
    ax.plot([a + (b - a) * .55, b - 2], [y + 2.2, y + 2.2], color=col, lw=lw)

def diode(ax, x, y0, y1, lw=1.6, col=CD, s=6):
    """diode verticale : anode en haut (y0), cathode (barre) en bas (y1) ; y0 > y1"""
    ym = (y0 + y1) / 2
    ax.plot([x, x], [y0, ym + s], color=col, lw=lw); ax.plot([x, x], [ym - s, y1], color=col, lw=lw)
    ax.add_patch(Polygon([[x - s, ym + s], [x + s, ym + s], [x, ym - s]], closed=True, fc="white", ec=col, lw=lw * .8))
    ax.plot([x - s, x + s], [ym - s, ym - s], color=col, lw=lw * 1.4)

def dot(ax, x, y, r=2.6, col="k"): ax.add_patch(Circle((x, y), r, fc=col, ec=col, zorder=5))

def hop(ax, x, y, col, r=4.5):
    """colonne verticale enjambant une rangée en (x,y)"""
    ax.add_patch(Rectangle((x - r - 1, y - r - 1), 2 * r + 2, 2 * r + 2, fc="white", ec="none", zorder=3))
    ax.add_patch(Arc((x, y), 2 * r, 2 * r, theta1=-90, theta2=90, color=col, lw=1.4, zorder=4))
    ax.plot([x, x], [y + r, y + r + 1.0], color=col, lw=1.4, zorder=4); ax.plot([x, x], [y - r - 1.0, y - r], color=col, lw=1.4, zorder=4)
    ax.plot([x - r, x - r + 0.001], [y, y], color=col, lw=1.4)

def resistor(ax, x, y0, y1, w=7):
    ym = (y0 + y1) / 2; ax.plot([x, x], [y0, ym - 14], "k", lw=1.5); ax.plot([x, x], [ym + 14, y1], "k", lw=1.5)
    ax.add_patch(Rectangle((x - w / 2, ym - 14), w, 28, fill=False, ec="k", lw=1.4))

# ============================================================ FEUILLE 1 : MATRICE
def feuille1():
    fig, ax = page()
    X0, DX, DY = 330, 118, 96
    Y0 = 1000                       # haut de la rangée 8
    ax.set_xlim(0, 1650); ax.set_ylim(0, 1170)
    ax.text(10, 1150, "Schéma de câblage des 64 cases", fontsize=19, fontweight="bold", va="top")
    ax.text(10, 1118, "Ampoule reed (RS) + diode 1N4148 (DS) par case, fil de cuivre nu Ø 0,5 — vue du plateau par le dessus : rangée 8 en haut, files a → h de gauche à droite, joueur en bas",
            fontsize=10, va="top", color="#444")
    yrow = {r: Y0 - (8 - r) * DY - 66 for r in range(1, 9)}            # fil de rangée r
    ynode = {r: yrow[r] + 60 for r in range(1, 9)}                       # point d'attache sur la colonne
    xcol = {i: X0 + i * DX for i in range(8)}
    ybot = yrow[1] - 70
    # colonnes
    for i in range(8):
        ax.plot([xcol[i], xcol[i]], [ynode[8] + 22, ybot], color=CC, lw=1.7, zorder=2)
        ax.text(xcol[i], ynode[8] + 36, COLS[i], color=CC, fontsize=15, fontweight="bold", ha="center")
        ax.text(xcol[i], ynode[8] + 62, f"GPIO {GC[i]}", color="#555", fontsize=8.5, ha="center")
    # rangées
    xr0, xr1 = 90, X0 + 7 * DX + 95
    for r in range(1, 9):
        ax.plot([xr0, xr1], [yrow[r]] * 2, color=CR, lw=1.7, zorder=1)
        ax.text(xr0 + 12, yrow[r] + 6, f"rangée {r}", color=CR, fontsize=12, fontweight="bold", ha="left")
        ax.text(xr0 + 112, yrow[r] + 7, f"GPIO {GR[r-1]}", color="#555", fontsize=8.5, ha="left")
    # cellules
    for r in range(1, 9):
        for i in range(8):
            x = xcol[i]; yn = ynode[r]; yr = yrow[r]
            dot(ax, x, yn, 2.8, CC)
            reed(ax, x, x + 50, yn)
            ax.plot([x + 50, x + 66], [yn, yn], color=CD, lw=1.5)
            diode(ax, x + 66, yn, yr)
            dot(ax, x + 66, yr, 2.8, CR)
            if i == 0 and r == 8:
                ax.text(x + 25, yn + 8, "RS a8", fontsize=7.5, ha="center", fontweight="bold")
                ax.text(x + 78, (yn + yr) / 2, "DS a8", fontsize=7.5, ha="left", va="center", fontweight="bold")
            if i == 0 and r == 8:
                pass
    # enjambements colonne/rangée (croisements isolés par une croix)
    for r in range(1, 9):
        for i in range(8):
            hop(ax, xcol[i], yrow[r], CC)
    ax.text(xcol[7] + 90, yrow[8] + 28, "(arc) croisement :\n  colonne au-dessus de la rangée,\n  isolé par une croix imprimée\n  (pas de contact)", fontsize=8.2, color="#444", va="top")
    # nappe colonnes (bas) + pull-ups
    ax.add_patch(Rectangle((xcol[0] - 40, ybot - 40), xcol[7] - xcol[0] + 80, 26, fc="#f0f0f0", ec="#888"))
    ax.text((xcol[0] + xcol[7]) / 2, ybot - 27, "nappe « colonnes » (8 conducteurs) → ESP32 — conducteur 1 = file a … 8 = file h", fontsize=9, ha="center", va="center")
    for i in range(8):
        x = xcol[i]; ax.plot([x, x], [ybot, ybot - 14], color=CC, lw=1.7)
        ax.plot([x, x], [ybot - 40, ybot - 62], color=CC, lw=1.7)
        resistor(ax, x, ybot - 62, ybot - 142)
        ax.plot([x, x], [ybot - 142, ybot - 158], "k", lw=1.5)
        ax.plot([x - 12, x + 12], [ybot - 158, ybot - 158], color="#c77700", lw=2.2)
        ref = "ajoutée" if i < 4 else f"R{37-i}"      # R30 = h, R31 = g, R32 = f, R33 = e
        ax.text(x + 9, ybot - 100, f"{ref}\n10 kΩ", fontsize=7.5, va="center")
        ax.text(x, ybot - 172, "3,3 V", fontsize=8, ha="center", color="#c77700", fontweight="bold")
    ax.text(xcol[0] - 52, ybot - 100, "tirage au 3,3 V :", fontsize=8.5, ha="right", va="center", color="#555")
    ax.text(xcol[0] - 52, ybot - 116, "8 résistances de 10 kΩ", fontsize=7.5, ha="right", va="center", color="#777")
    # nappe rangées (gauche)
    ax.add_patch(Rectangle((xr0 - 26, yrow[1] - 14), 26, yrow[8] - yrow[1] + 28, fc="#f0f0f0", ec="#888"))
    ax.text(xr0 - 13, (yrow[1] + yrow[8]) / 2, "nappe « rangées » (8 conducteurs, n° = rangée) → ESP32", rotation=90, fontsize=9, ha="center", va="center")
    for r in range(1, 9):
        ax.plot([xr0 - 179, xr0 - 120 - 2], [yrow[r]] * 2, color=CR, lw=1.7, alpha=0)  # (réservé)
    # légende
    lx, ly = 1280, 590
    ax.add_patch(Rectangle((lx - 10, ly - 330), 360, 360, fc="#fafafa", ec="#bbb"))
    ax.text(lx, ly + 10, "Lecture de la matrice", fontsize=12, fontweight="bold")
    txt = ["Rangées 1 à 8 : sorties à drain ouvert.",
           "L'ESP32 tire UNE rangée à 0 V ; les 7 autres",
           "restent en haute impédance.",
           "Colonnes a à h : entrées tirées au 3,3 V.",
           "Une colonne lue à 0 = ampoule fermée (aimant",
           "de la pièce) : case occupée.",
           "Sens du courant : 3,3 V → tirage → colonne →",
           "ampoule → diode (anode côté ampoule) → rangée.",
           "La diode évite les cases fantômes quand",
           "plusieurs pièces sont posées.",
           "",
           "Total : 64 ampoules RS, 64 diodes DS,",
           "64 croisements, 192 soudures dans les cases",
           "(3 par case) + 16 sur les nappes = 208."]
    for k, t in enumerate(txt): ax.text(lx, ly - 22 - 20 * k, t, fontsize=9.2)
    return fig

# ============================================================ FEUILLE 2 : UNE CASE
def feuille2():
    fig, ax = page()
    ax.set_xlim(0, 1650); ax.set_ylim(0, 1170)
    ax.text(10, 1150, "Une case en détail (exemple : case a1, indices i = 0 pour la file a, j = 0 pour la rangée 1)", fontsize=17, fontweight="bold", va="top")
    # ---- schéma électrique
    ax.text(60, 1060, "Schéma électrique", fontsize=13, fontweight="bold")
    xc, yn, yr = 130, 900, 700
    ax.plot([xc, xc], [1000, 560], color=CC, lw=2.2); ax.text(xc - 12, 1008, "fil de colonne (file a)", color=CC, fontsize=10.5, ha="center", fontweight="bold")
    ax.text(xc - 12, 990, "→ GPIO 26 via la nappe", color="#555", fontsize=8.5, ha="center")
    dot(ax, xc, yn, 5, CC); ax.text(xc - 20, yn + 14, "①", fontsize=15)
    reed(ax, xc, xc + 270, yn, lw=2.4, h=16)
    ax.text(xc + 30, yn + 34, "RS a1 — ampoule reed normalement ouverte (Ø ≤ 2,8 × 14 mm)", fontsize=9.5, ha="left")
    ax.text(xc + 135, yn - 28, "se ferme sous l'aimant de la pièce", fontsize=9, ha="center", color="#555")
    ax.plot([xc + 270, xc + 330], [yn, yn], color=CD, lw=2.4); dot(ax, xc + 330, yn, 5); ax.text(xc + 342, yn + 14, "②", fontsize=15)
    diode(ax, xc + 330, yn, yr, lw=2.4, s=14)
    ax.text(xc + 360, (yn + yr) / 2 + 22, "DS a1 — diode 1N4148", fontsize=9.5)
    ax.text(xc + 360, (yn + yr) / 2 + 2, "anode en haut (côté ampoule)", fontsize=9, color="#555")
    ax.text(xc + 360, (yn + yr) / 2 - 18, "cathode = bague noire en bas", fontsize=9, color="#555")
    dot(ax, xc + 330, yr, 5, CR); ax.text(xc + 342, yr - 24, "③", fontsize=15)
    ax.plot([60, 640], [yr, yr], color=CR, lw=2.2); ax.text(65, yr + 12, "fil de rangée (rangée 1) → GPIO 21 via la nappe", color=CR, fontsize=10.5, fontweight="bold")
    ax.annotate("", xy=(xc + 150, yn + 75), xytext=(xc, yn + 75), arrowprops=dict(arrowstyle="->", color="#2e7d32", lw=1.6))
    ax.text(xc + 160, yn + 75, "courant (colonne tirée au 3,3 V, rangée tirée à 0 V)", fontsize=8.5, color="#2e7d32", va="center")
    hop(ax, xc, 600, CC)
    ax.plot([60, 640], [600, 600], color=CR, lw=2.2); ax.text(65, 612, "rangée 2 (croisement avec la colonne a : croix isolante)", color=CR, fontsize=8.5)
    # tableau de test
    ax.text(60, 500, "Contrôles à l'ohmmètre", fontsize=12.5, fontweight="bold")
    for k, t in enumerate(["• colonne a ↔ rangée 1, sans pièce : circuit ouvert (ampoule ouverte).",
                           "• avec un aimant de pièce sur la case : conduit dans le sens colonne → rangée seulement",
                           "  (diode : ≈ 0,5 à 0,7 V en test diode, rien dans l'autre sens).",
                           "• colonne ↔ colonne voisine, rangée ↔ rangée voisine : circuit ouvert.",
                           "• chaque colonne ↔ chaque rangée à un croisement : circuit ouvert (croix en place).",
                           "• tester les 64 cases AVANT de coller les cases de bois (inaccessibles ensuite)."]):
        ax.text(60, 470 - 21 * k, t, fontsize=9.5)
    # ---- implantation dans la case
    ax.text(830, 1060, "Implantation dans la case (vue de dessus, coin a1 de la case = 0, cotes en mm, axes de fraise)", fontsize=13, fontweight="bold")
    S = 11.0; ox, oy = 880, 240            # échelle px/mm, origine
    def P(x, y): return (ox + x * S, oy + y * S)
    ax.add_patch(Rectangle(P(0, 0), 51 * S, 51 * S, fc="#faf6ee", ec="#999", lw=1.4))
    ax.text(P(2, 48)[0], P(2, 48)[1], "case 51 × 51", fontsize=8, color="#888", va="center")
    # rainures : colonne x=17.5 de y=0 à 51 (case) ; rangée y=13.5 de x=0 à 51 ; L
    g = 3 * S
    ax.add_patch(Rectangle(P(17.5 - 1.5, -3), 3 * S, 57 * S, fc="#ead9b8", ec="none"))
    ax.add_patch(Rectangle(P(-3, 13.5 - 1.5), 57 * S, 3 * S, fc="#ead9b8", ec="none"))
    # L : y=25.5 de x=17.5 à 44.5 ; descente x=44.5 de y=25.5 à 13.5
    ax.add_patch(Rectangle(P(17.5 - 1.5, 25.5 - 1.5), 30 * S, 3 * S, fc="#ead9b8", ec="none"))
    ax.add_patch(Rectangle(P(44.5 - 1.5, 13.5 - 1.5), 3 * S, 15 * S, fc="#ead9b8", ec="none"))
    # fils
    ax.plot(*zip(P(17.5, -3), P(17.5, 54)), color=CC, lw=2.4)
    ax.plot(*zip(P(-3, 13.5), P(54, 13.5)), color=CR, lw=2.4)
    # ampoule : verre 25.5..39.5 sur y=25.5 ; pattes vers 17.5 et 44.5
    ax.plot(*zip(P(17.5, 25.5), P(25.5, 25.5)), color=CD, lw=1.6)
    ax.add_patch(Rectangle(P(25.5, 25.5 - 1.3), 14 * S, 2.6 * S, fc="#cfe8f4", ec=CD, lw=1.4))
    ax.plot(*zip(P(39.5, 25.5), P(44.5, 25.5)), color=CD, lw=1.6)
    ax.text(*P(32.5, 28.2), "ampoule reed RS\nverre Ø ≤ 2,8, x 25,5 → 39,5", fontsize=8.5, ha="center", va="bottom")
    # diode verticale x=44.5, corps 3.6 entre 24.5-… : anode haut, barre bas ; corps centré à 19.5
    ax.plot(*zip(P(44.5, 25.5), P(44.5, 21.3)), color=CD, lw=1.6)
    ax.add_patch(Rectangle(P(44.5 - 1.0, 17.7), 2.0 * S, 3.6 * S, fc="#f3d9a4", ec=CD, lw=1.2))
    ax.plot(*zip(P(44.5 - 1.0, 18.3), P(44.5 + 1.0, 18.3)), color="k", lw=2.8)
    ax.plot(*zip(P(44.5, 17.7), P(44.5, 13.5)), color=CD, lw=1.6)
    ax.text(*P(46.2, 20.2), "diode DS\n1N4148", fontsize=8, va="center")
    ax.text(*P(46.2, 23.6), "anode", fontsize=7.5, color="#555", va="center"); ax.text(*P(46.2, 16.9), "bague = cathode", fontsize=7.5, color="#555", va="center")
    for n, (x, y, dx, dy) in zip("①②③", [(17.5, 25.5, -3.2, 2.2), (44.5, 25.5, 1.3, 1.6), (44.5, 13.5, 1.3, -3.2)]):
        dot(ax, *P(x, y), 4.2, "#c00000"); ax.text(*P(x + dx, y + dy), n, fontsize=14, color="#c00000", ha="center", va="center")
    # croix isolante au croisement colonne/rangée en (17.5, 13.5)
    ax.add_patch(Rectangle(P(17.5 - 4, 13.5 - 1.4), 8 * S, 2.8 * S, fc="#bbb", ec="#555", alpha=.75, zorder=3))
    ax.add_patch(Rectangle(P(17.5 - 1.4, 13.5 - 4), 2.8 * S, 8 * S, fc="#bbb", ec="#555", alpha=.75, zorder=3))
    ax.text(*P(22.0, 9.0), "croix isolante 8 × 8 (ép. 2,3)", fontsize=8, ha="left", va="center")
    # trous traversants
    ax.add_patch(Circle(P(17.5, 5), 1.0 * S, fc="white", ec="k", lw=1.2)); ax.text(*P(20, 4.6), "Ø 2 traversant", fontsize=7.5)
    ax.text(*P(17.5 - 2.2, 50), "colonne a\n(x = 17,5)", fontsize=8, color=CC, ha="right", va="top")
    ax.text(*P(1, 13.5 - 3.4), "rangée 1 (y = 13,5)", fontsize=8, color=CR, ha="left", va="top")
    # tableau des soudures
    ax.add_patch(Rectangle((830, 40), 780, 110, fc="#fafafa", ec="#bbb"))
    sol = ["① colonne ↔ patte gauche de l'ampoule : (17,5 + 51 i ; 25,5 + 51 j)",
           "② patte droite de l'ampoule ↔ anode de la diode : (44,5 + 51 i ; 25,5 + 51 j)",
           "③ cathode (bague) de la diode ↔ fil de rangée : (44,5 + 51 i ; 13,5 + 51 j)",
           "Patte libre : 8 mm entre la colonne et le verre, 5 mm entre le verre et la diode.  Diode verticale, anode en haut."]
    for k, t in enumerate(sol): ax.text(845, 130 - 22 * k, t, fontsize=9.3)
    ax.text(830, 170, "Soudures (3 par case)", fontsize=11.5, fontweight="bold")
    return fig

if __name__ == "__main__":
    with PdfPages("Schema cablage des cases.pdf") as pdf:
        for f in (feuille1(), feuille2()): pdf.savefig(f); 
    for n, f in enumerate((feuille1(), feuille2()), 1): f.savefig(f"c{n}.png", dpi=70)
