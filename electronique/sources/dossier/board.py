"""Carte de jonction (V1) : modèle (trous, nets, fils), contrôle automatique, dessins dessus / dessous.
Repère : colonne c = 1..16 de gauche à droite, ligne r = 1..28 de haut en bas, VUE DE DESSUS.
Alimentation 5 V par un mini abaisseur MP1584EN hors carte, relié par 4 fils soudés en (2,27) à (8,27).
Câblage de l'ESP32 « 8 et 8 » ; 8 tirages de 10 kΩ sur les colonnes."""
import html
from svg import COL

COLS, ROWS = 16, 28
LC, RC = 2, 12

ESP_L = ["EN", "36", "39", "34", "35", "32", "33", "25", "26", "27", "14", "12", "13", "GND", "VIN"]
ESP_R = ["23", "22", "TX0", "RX0", "21", "19", "18", "5", "17", "16", "4", "2", "15", "GND", "3V3"]
GPIO_NUM = {"TX0": "1", "RX0": "3"}
FN = {
    "36": "h", "39": "g", "34": "f", "35": "e", "32": "d", "33": "c", "25": "b", "26": "a",
    "27": "X−", "14": "Y−", "13": "DIR A", "12": "G12", "23": "STEP A", "22": "STEP B",
    "21": "rg1", "19": "rg2", "18": "rg3", "5": "rg4", "17": "rg5", "16": "rg6", "4": "rg7", "2": "rg8", "15": "DIR B",
    "GND": "GND", "VIN": "P5", "3V3": "3V3", "EN": "EN", "TX0": "LED", "RX0": "RX0",
}
JG_ROWS = [2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 13]
JD_ROWS = [1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15]

pins = {}
comps = []


def comp(ref, kind, pts, label="", **kw):
    comps.append(dict(ref=ref, kind=kind, pts=pts, label=label, **kw))
    for (c, r, nom, net) in pts:
        assert (c, r) not in pins, f"trou {c},{r} déjà pris par {pins[(c, r)]}"
        pins[(c, r)] = (ref, nom, net)


comp("U1", "esp", [(LC, i + 1, ESP_L[i], FN[ESP_L[i]]) for i in range(15)] + [(RC, i + 1, ESP_R[i], FN[ESP_R[i]]) for i in range(15)],
     "ESP32 WROOM-32D 30 broches sur 2 barrettes femelles 1 × 15")
comp("JG", "hdrL", [(1, r, FN[ESP_L[r - 1]], FN[ESP_L[r - 1]]) for r in JG_ROWS], "barrette mâle coudée 1 × 12 (ligne 12 sans broche)")
comp("JD", "hdrR", [(13, r, FN[ESP_R[r - 1]], FN[ESP_R[r - 1]]) for r in JD_ROWS], "barrette mâle coudée 1 × 15 (ligne 4 sans broche)")
for k, (ref, r) in enumerate([("R30", 2), ("R31", 3), ("R32", 4), ("R33", 5), ("R34", 6), ("R35", 7), ("R36", 8), ("R37", 9)]):
    comp(ref, "res", [(3, r, "", FN[ESP_L[r - 1]]), (7, r, "", "3V3")], "10 kΩ couchée")
comp("R1", "res", [(3, 12, "", "G12"), (7, 12, "", "GATE")], "220 Ω couchée")
comp("R2", "res", [(3, 16, "", "GND"), (7, 16, "", "GATE")], "10 kΩ couchée")
comp("C2", "cap", [(2, 20, "+", "P5"), (3, 20, "−", "GND")], "100 µF 25 V", d=6.3, ctr=(2.5, 20))
comp("C1", "cap", [(11, 20, "+", "P19"), (12, 21, "−", "GND")], "330 µF 25 V", d=8, ctr=(11.5, 20.5))
comp("Q1", "to220", [(15, 19, "G", "GATE"), (15, 20, "D", "DRN"), (15, 21, "S", "GND")], "IRLZ44N debout")
comp("D1", "diode", [(14, 23, "K", "P19"), (16, 23, "A", "DRN")], "SB5100 Schottky 5 A 100 V, bague sur K")
comp("ABS_S", "fil", [(2, 27, "+5 V", "P5"), (4, 27, "GND", "GND")], "sortie 5 V", sub="MP1584")
comp("ABS_E", "fil", [(6, 27, "+17", "P19"), (8, 27, "GND", "GND")], "entrée 17 V", sub="MP1584")
comp("J2", "bornier", [(10, 27, "+17", "P19"), (12, 27, "GND", "GND")], "ENTRÉE + SHIELD (2 fils par vis)")
comp("J6", "bornier", [(14, 27, "L1+", "P19"), (16, 27, "L1−", "DRN")], "électroaimant L1")

wires = []


def w(net, pts, kind="nu", note=""):
    wires.append(dict(net=net, pts=pts, kind=kind, note=note))


for r in JG_ROWS:
    w(FN[ESP_L[r - 1]], [(1, r), (2, r)], "pont")
for r in JD_ROWS:
    w(FN[ESP_R[r - 1]], [(12, r), (13, r)], "pont")
for r in range(2, 10):
    w(FN[ESP_L[r - 1]], [(2, r), (3, r)], "pont")
w("G12", [(2, 12), (3, 12)], "pont")
w("GND", [(2, 14), (3, 14)], "pont")
w("3V3", [(7, 2), (7, 9)], "nu", "3,3 V des tirages")
w("3V3", [(7, 5), (11, 5), (11, 15), (12, 15)], "nu", "3,3 V vers les tirages")
w("GATE", [(7, 12), (7, 16), (7, 17), (14, 17), (14, 19), (15, 19)], "nu", "grille : R1 → R2 → Q1")
w("P5", [(2, 27), (2, 15)], "nu", "+5 V : sortie du MP1584 → C2 → VIN")
w("GND", [(3, 14), (3, 28)], "nu", "masse gauche : ESP32, R2, C2")
w("GND", [(3, 28), (15, 28)], "nu", "bus de masse (bord)")
for c in (4, 8, 12):
    w("GND", [(c, 27), (c, 28)], "nu")
w("GND", [(15, 21), (15, 28)], "nu", "masse droite : Q1 S")
w("GND", [(12, 21), (15, 21)], "nu", "C1 − → source de Q1 (ligne 21)")
w("P19", [(6, 25), (14, 25)], "nu", "bus +19,5 V")
for c in (6, 10):
    w("P19", [(c, 27), (c, 25)], "nu")
w("P19", [(14, 27), (14, 23)], "nu", "L1+ et D1 K")
w("P19", [(11, 20), (11, 25)], "nu", "C1 +")
w("DRN", [(15, 20), (16, 20), (16, 27)], "nu", "drain : Q1 D → D1 A → L1−")

bodies = {
    "U1": ("rect", 1.2, -2.6, 12.8, 17.6, "haut"),
    "C2": ("circ", 2.5, 20, 6.3 / 2.54 / 2, None, "haut"),
    "C1": ("circ", 11.5, 20.5, 8 / 2.54 / 2, None, "haut"),
    "Q1": ("rect", 14.1, 18.0, 16.0, 22.0, "haut"),
    "D1": ("rect", 13.47, 22.47, 14.53, 23.53, "haut"),
    "J2": ("rect", 9.0, 24.5, 13.0, 28.4, "bornier"), "J6": ("rect", 13.0, 24.5, 17.0, 28.4, "bornier"),
    "fiches JD": ("rect", 13.5, 0.5, 19.0, 15.5, "bas"),
    "prise USB-C": ("rect", 4.6, 17.6, 9.4, 24.4, "couloir"),
}


def holes(a, b):
    (c1, r1), (c2, r2) = a, b
    assert c1 == c2 or r1 == r2, f"segment oblique {a}-{b}"
    if c1 == c2:
        s = 1 if r2 >= r1 else -1
        return [(c1, r) for r in range(r1, r2 + s, s)]
    s = 1 if c2 >= c1 else -1
    return [(c, r1) for c in range(c1, c2 + s, s)]


def check():
    errs = []
    used = {}
    for wr in wires:
        for a, b in zip(wr["pts"], wr["pts"][1:]):
            for h in holes(a, b):
                if not (1 <= h[0] <= COLS and 1 <= h[1] <= ROWS):
                    errs.append(f"trou hors carte {h}")
                if h in pins and pins[h][2] != wr["net"]:
                    errs.append(f"fil {wr['net']} sur la broche {pins[h]} en {h}")
                if h in used and used[h] != wr["net"]:
                    errs.append(f"fils {used[h]} et {wr['net']} se touchent en {h}")
                used[h] = wr["net"]
    for (h, (ref, nom, net)) in pins.items():
        if net in ("P19", "GND", "P5", "DRN", "GATE", "3V3") and h not in used and ref != "U1":
            errs.append(f"broche non reliée {ref} {nom} en {h}")
    for (h, (ref, nom, net)) in pins.items():
        if ref in ("JG", "JD") and h not in used:
            errs.append(f"broche de connecteur non reliée {ref} ligne {h[1]}")
    par = {}

    def f(x):
        par.setdefault(x, x)
        while par[x] != x:
            par[x] = par[par[x]]
            x = par[x]
        return x
    for wr in wires:
        hs = [h for a, b in zip(wr["pts"], wr["pts"][1:]) for h in holes(a, b)]
        for h in hs[1:]:
            par[f(h)] = f(hs[0])
    par[f((2, 14))] = f((12, 14))
    for net in ("P19", "GND", "P5", "DRN", "GATE", "3V3", "LED"):
        roots = {f(h) for h, p in pins.items() if p[2] == net}
        if len(roots) > 1:
            errs.append(f"net {net} coupé en {len(roots)} morceaux")

    def box(b):
        if b[0] == "rect":
            return b[1], b[2], b[3], b[4]
        return b[1] - b[3], b[2] - b[3], b[1] + b[3], b[2] + b[3]
    tall = [k for k, b in bodies.items() if b[5] in ("haut", "bornier", "couloir", "bas")]
    for i, a in enumerate(tall):
        for b in tall[i + 1:]:
            if {a, b} <= {"U1", "fiches JD"} or {a, b} == {"U1", "prise USB-C"}:
                continue
            A, B = bodies[a], bodies[b]
            if A[0] == "circ" or B[0] == "circ":
                ci, ot = (A, B) if A[0] == "circ" else (B, A)
                if ot[0] == "circ":
                    d = ((ci[1] - ot[1]) ** 2 + (ci[2] - ot[2]) ** 2) ** .5
                    hit = d < ci[3] + ot[3]
                else:
                    x0, y0, x1, y1 = box(ot)
                    nx, ny = min(max(ci[1], x0), x1), min(max(ci[2], y0), y1)
                    hit = ((nx - ci[1]) ** 2 + (ny - ci[2]) ** 2) ** .5 < ci[3]
            else:
                ax0, ay0, ax1, ay1 = box(A)
                bx0, by0, bx1, by1 = box(B)
                hit = ax0 < bx1 and bx0 < ax1 and ay0 < by1 and by0 < ay1
                if hit and (A[5] == "bornier" and B[5] == "bornier"):
                    hit = False
            if hit:
                errs.append(f"encombrements {a} / {b}")
    return errs


def joints():
    """Points de soudure : 1 par broche de composant (ou par fil soudé) + 1 par extrémité ou coude de fil sur un trou libre."""
    n_pins = sum(1 for (c, r) in pins)
    extra = set()
    every = set()
    for wr in wires:
        if wr["kind"] == "pont":
            continue
        for p in wr["pts"]:
            if p not in pins:
                extra.add(p)
        for a, b in zip(wr["pts"], wr["pts"][1:]):
            for h in holes(a, b):
                if h not in pins:
                    every.add(h)
    return n_pins, len(extra), len(every)


# ---------------------------------------------------------------- dessin
P, M, TOP = 24, 70, 120
NETCOL = {"P19": COL["P19"], "GND": "#9aa1a6", "P5": COL["P5"], "3V3": COL["3V3"], "GATE": COL["GATE"], "DRN": COL["DRN"], "LED": COL["LED"]}
CHANGED = {"ABS_S", "ABS_E"}


def xy(c, r, mir):
    cc = (COLS + 1 - c) if mir else c
    return M + cc * P, TOP + r * P


def draw(mir):
    W = 2 * M + (COLS + 1) * P + 150
    H = TOP + (ROWS + 4) * P + 40
    o = [f'<svg class="d board" viewBox="0 0 {W} {H}" role="img" aria-label="Carte de jonction, vue de {"dessous" if mir else "dessus"}" font-family="inherit">']
    o.append('<g transform="translate(75,0)">')
    x0, y0 = xy(0.45 if not mir else COLS + 0.55, 0.45, mir)
    x1, y1 = xy(COLS + 0.55 if not mir else 0.45, ROWS + 0.55, mir)
    o.append(f'<rect x="{min(x0, x1)}" y="{y0}" width="{abs(x1 - x0)}" height="{y1 - y0}" rx="5" fill="#123524" stroke="#0a1f15" stroke-width="2"/>')
    for c in range(1, COLS + 1):
        for r in range(1, ROWS + 1):
            x, y = xy(c, r, mir)
            o.append(f'<circle cx="{x}" cy="{y}" r="5.2" fill="#a88a4a"/><circle cx="{x}" cy="{y}" r="1.8" fill="#0b0b0b"/>')
    for c in (1, 4, 8, 12, 16):
        x, y = xy(c, ROWS + 2.35, mir)
        o.append(f'<text x="{x}" y="{y + 4}" text-anchor="middle" font-size="10.5" fill="var(--soft)">col. {c}</text>')
    for r in (1, 5, 10, 15, 20, 25, 28):
        x, y = xy(COLS + 1.05 if not mir else 0, r, False)
        xl = M + (COLS + 3.6) * P if not mir else M
        o.append(f'<text x="{xl + (0 if not mir else -2)}" y="{y + 4}" text-anchor="{"start" if not mir else "end"}" font-size="10.5" fill="var(--soft)">l. {r}</text>')
    o += top_layer() if not mir else bottom_layer()
    o.append("</g></svg>")
    return "\n".join(o)


def lab(x, y, s, size=10, anchor="middle", fill="#fff", weight=400):
    return (f'<text x="{x:.1f}" y="{y:.1f}" text-anchor="{anchor}" font-size="{size}" font-weight="{weight}" fill="{fill}" '
            f'stroke="#000" stroke-width="2.6" paint-order="stroke">{html.escape(s)}</text>')


def top_layer():
    o = []
    X = lambda c, r: xy(c, r, False)
    a, b = X(13.5, 0.5), X(17.2, 15.5)
    o.append(f'<rect x="{a[0]}" y="{a[1]}" width="{b[0] - a[0]}" height="{b[1] - a[1]}" fill="#2f6fd6" fill-opacity="0.13" stroke="#2f6fd6" stroke-dasharray="5 4"/>')
    for k, tx in enumerate(("fiches Dupont", "de JD : rien", "au-dessous")):
        o.append(f'<text x="{b[0] + 6}" y="{X(0, 3.2)[1] + k * 13}" font-size="10" fill="#2f6fd6">{tx}</text>')
    a, b = X(4.6, 17.7), X(9.4, 24.3)
    o.append(f'<rect x="{a[0]}" y="{a[1]}" width="{b[0] - a[0]}" height="{b[1] - a[1]}" fill="#E3C41A" fill-opacity="0.12" stroke="#E3C41A" stroke-dasharray="6 4"/>')
    o.append(lab((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 3, "couloir de la", 9.5, fill="#f3e08a"))
    o.append(lab((a[0] + b[0]) / 2, (a[1] + b[1]) / 2 + 15, "fiche USB-C", 9.5, fill="#f3e08a"))
    for cp in comps:
        k, pts = cp["kind"], cp["pts"]
        if k == "esp":
            xa, ya = X(1.2, -2.6)
            xb, yb = X(12.8, 17.6)
            o.append(f'<rect x="{xa}" y="{ya}" width="{xb - xa}" height="{yb - ya}" rx="4" fill="#202020" fill-opacity="0.55" stroke="#ddd" stroke-dasharray="5 4"/>')
            xm, ym = X(4, -2.4)
            o.append(f'<rect x="{xm}" y="{ym}" width="{6 * P}" height="{2.4 * P}" fill="#555"/>')
            o.append(lab(X(7, -1.0)[0], X(7, -1.0)[1], "antenne (dépasse du bord)", 9))
            xu, yu = X(5.7, 16.4)
            o.append(f'<rect x="{xu}" y="{yu}" width="{2.6 * P}" height="{1.3 * P}" rx="2" fill="#aaa"/>')
            o.append(lab(X(7, 7.6)[0], X(7, 7.6)[1], "U1 ESP32", 13, weight=700))
            o.append(lab(X(7, 8.5)[0], X(7, 8.5)[1], "sur barrettes femelles", 9.5, fill="#ddd"))
            o.append(lab(X(7, 13.7)[0], X(7, 13.7)[1] + 3, "sous le module : R30–R37,", 9, fill="#ddd"))
            o.append(lab(X(7, 14.4)[0], X(7, 14.4)[1] + 6, "R1 et R2 couchées", 9, fill="#ddd"))
            for (c, r, n, net) in pts:
                x, y = X(c, r)
                o.append(f'<rect x="{x - 5.5}" y="{y - 5.5}" width="11" height="11" fill="#111" stroke="#E3C41A" stroke-width="1"/>')
                tx = x + 9 if c == LC else x - 9
                o.append(lab(tx, y + 3.5, n, 8.5, "start" if c == LC else "end", "#fff"))
        elif k in ("hdrL", "hdrR"):
            for (c, r, n, net) in pts:
                x, y = X(c, r)
                o.append(f'<rect x="{x - 6}" y="{y - 6}" width="12" height="12" fill="#151515"/>')
                if k == "hdrL":
                    o.append(f'<line x1="{x}" y1="{y}" x2="{x - 2.4 * P}" y2="{y}" stroke="#E3C41A" stroke-width="3"/>')
                    o.append(f'<text x="{x - 2.6 * P}" y="{y + 4}" text-anchor="end" font-size="10.5" font-weight="600" fill="currentColor">{html.escape(n)}</text>')
                else:
                    o.append(f'<line x1="{x}" y1="{y}" x2="{x + 2.4 * P}" y2="{y}" stroke="#E3C41A" stroke-width="3"/>')
                    o.append(lab(x + 2.6 * P, y + 3.5, n, 9.5, "start", "#f6a6d6" if net == "LED" else "#fff", 600))
            x, y = X(pts[0][0] + (-1.2 if k == "hdrL" else 1.2), -0.6)
            o.append(f'<text x="{x}" y="{y}" text-anchor="middle" font-size="12" font-weight="700" fill="currentColor">{cp["ref"]}</text>')
        elif k == "res":
            (c1, r1, _, _), (c2, r2, _, _) = pts
            x1, y1 = X(c1, r1)
            x2, y2 = X(c2, r2)
            o.append(f'<line x1="{x1}" y1="{y1}" x2="{x2}" y2="{y2}" stroke="#ccc" stroke-width="1.6"/>')
            o.append(f'<rect x="{(x1 + x2) / 2 - 20}" y="{y1 - 6}" width="40" height="12" rx="5" fill="#D9C08F" stroke="#7a6a40"/>')
            o.append(f'<text x="{(x1 + x2) / 2}" y="{y1 + 3.5}" text-anchor="middle" font-size="8.5" fill="#000">{cp["ref"]}</text>')
        elif k == "cap":
            cx, cy = X(*cp["ctr"])
            rr = cp["d"] / 2.54 / 2 * P
            o.append(f'<circle cx="{cx}" cy="{cy}" r="{rr}" fill="#111" fill-opacity="0.92" stroke="#0b2050" stroke-width="1"/>')
            o.append(f'<path d="M{cx - rr * 0.6} {cy + rr * 0.8} A{rr} {rr} 0 0 0 {cx + rr * 0.6} {cy + rr * 0.8}" fill="none" stroke="#bbb" stroke-width="3"/>')
            for (c, r, n, net) in pts:
                x, y = X(c, r)
                o.append(f'<circle cx="{x}" cy="{y}" r="3" fill="#ddd"/>')
                o.append(lab(x + (-9 if n == "+" else 9), y + 4, n, 11, "middle", "#fff", 700))
            o.append(lab(cx, cy + rr + 12, f'{cp["ref"]} {cp["label"]}', 9.5))
        elif k == "to220":
            xa, ya = X(14.1, 18.0)
            o.append(f'<rect x="{xa}" y="{ya}" width="{1.3 * P}" height="{4 * P}" fill="#2a2a2a" stroke="#777"/><rect x="{xa + 1.3 * P}" y="{ya}" width="{0.5 * P}" height="{4 * P}" fill="#c0c0c0"/>')
            for (c, r, n, net) in pts:
                x, y = X(c, r)
                o.append(f'<circle cx="{x}" cy="{y}" r="3" fill="#ddd"/>')
                o.append(lab(x - 1.5 * P, y + 3.5, n, 9.5, "middle", "#fff", 600))
            o.append(f'<text x="{X(17.0, 20)[0]}" y="{X(17.0, 20)[1] + 4}" font-size="12" font-weight="700" fill="currentColor">Q1</text>')
            o.append(f'<text x="{X(17.0, 21)[0]}" y="{X(17.0, 21)[1] + 4}" font-size="9.5" fill="var(--soft)">languette</text>')
            o.append(f'<text x="{X(17.0, 21.6)[0]}" y="{X(17.0, 21.6)[1] + 6}" font-size="9.5" fill="var(--soft)">= drain</text>')
        elif k == "diode":
            (c1, r1, _, _), (c2, r2, _, _) = pts
            x1, y1 = X(c1, r1)
            x2, y2 = X(c2, r2)
            o.append(f'<path d="M{x1} {y1} Q{(x1 + x2) / 2} {y1 - 16} {x2} {y2}" fill="none" stroke="#ccc" stroke-width="1.6"/>')
            o.append(f'<circle cx="{x1}" cy="{y1}" r="6.5" fill="#111" stroke="#ddd" stroke-width="2.4"/>')
            o.append(lab(x1 - 10, y1 + 4, "D1", 10, "end", weight=700))
            o.append(lab(x1, y1 + 19, "K (bague)", 8.5))
            o.append(lab(x2 + 2, y2 + 19, "A", 8.5))
        elif k == "fil":
            xs = []
            for (c, r, n, net) in pts:
                x, y = X(c, r)
                y2 = X(c, 28.95)[1]
                xs.append(x)
                o.append(f'<line x1="{x}" y1="{y}" x2="{x}" y2="{y2}" stroke="#000" stroke-width="7" stroke-linecap="round"/>')
                o.append(f'<line x1="{x}" y1="{y}" x2="{x}" y2="{y2}" stroke="{NETCOL[net]}" stroke-width="4.4" stroke-linecap="round"/>')
                o.append(f'<circle cx="{x}" cy="{y}" r="5" fill="#e6e6e6" stroke="#E3C41A" stroke-width="2"/>')
                o.append(f'<text x="{x}" y="{X(c, 29.55)[1] + 4}" text-anchor="middle" font-size="10" fill="currentColor">{html.escape(n)}</text>')
            cx = (xs[0] + xs[-1]) / 2
            o.append(lab(cx, X(0, 25.5)[1] + 4, cp["label"], 10, fill="#f3e08a", weight=700))
            o.append(lab(cx, X(0, 26.25)[1] + 4, cp["sub"], 9, fill="#f3e08a"))
        elif k == "bornier":
            (c1, r1, n1, _), (c2, r2, n2, _) = pts
            x1, y1 = X(c1 - 1, 24.5)
            x2, y2 = X(c2 + 1, 28.4)
            o.append(f'<rect x="{x1}" y="{y1}" width="{x2 - x1}" height="{y2 - y1}" rx="3" fill="#2F7FD6" stroke="#174a85" stroke-width="1.5"/>')
            for (c, r, n, _) in pts:
                x, y = X(c, r)
                o.append(f'<circle cx="{x}" cy="{X(c, 25.6)[1]}" r="6" fill="#ddd" stroke="#555"/><line x1="{x - 4}" y1="{X(c, 25.6)[1] - 4}" x2="{x + 4}" y2="{X(c, 25.6)[1] + 4}" stroke="#555" stroke-width="1.6"/>')
                o.append(f'<circle cx="{x}" cy="{y}" r="3" fill="#e6e6e6"/>')
                o.append(f'<text x="{x}" y="{X(c, 29.2)[1] + 4}" text-anchor="middle" font-size="10" fill="currentColor">{html.escape(n)}</text>')
            o.append(lab((x1 + x2) / 2, y1 - 6, cp["ref"], 11, weight=700))
    o.append(f'<text x="{X(8.5, 30.6)[0]}" y="{X(8.5, 31.5)[1] + 4}" text-anchor="middle" font-size="10.5" fill="var(--soft)">↓ fils du MP1584 soudés à gauche ; fils de J2 et J6 entrés par le bord bas ↓</text>')
    return o


def bottom_layer():
    o = []
    X = lambda c, r: xy(c, r, True)
    order = sorted(wires, key=lambda wr: {"pont": 3, "nu": 1, "iso": 2}[wr["kind"]])
    for wr in order:
        pts = " ".join(f"{X(c, r)[0]},{X(c, r)[1]}" for (c, r) in wr["pts"])
        color = NETCOL.get(wr["net"], COL["BR"])
        if wr["kind"] == "pont":
            color = COL["BR"] if wr["net"] not in NETCOL else NETCOL[wr["net"]]
            o.append(f'<polyline points="{pts}" fill="none" stroke="#000" stroke-width="7.5" stroke-linecap="round"/>')
            o.append(f'<polyline points="{pts}" fill="none" stroke="{color}" stroke-width="5" stroke-linecap="round"/>')
        else:
            wdt = 5 if wr["net"] in ("P19", "GND", "P5", "DRN") else 3.6
            o.append(f'<polyline points="{pts}" fill="none" stroke="#000" stroke-width="{wdt + 2.6}" stroke-linecap="round" stroke-linejoin="round"/>')
            o.append(f'<polyline points="{pts}" fill="none" stroke="{color}" stroke-width="{wdt}" stroke-linecap="round" stroke-linejoin="round"/>')
    for (c, r), (ref, n, net) in pins.items():
        x, y = X(c, r)
        hl = ref in CHANGED
        o.append(f'<circle cx="{x}" cy="{y}" r="5.4" fill="{"#f3e08a" if hl else "#d9d9d9"}" stroke="#222" stroke-width="1.4"/>')
    for (c, r), s in {(9.3, 24.4): "≈ +17 V", (9.3, 28.55): "MASSE", (3.0, 23.6): "MASSE", (2.0, 17.7): "+5 V",
                      (9.0, 4.4): "3,3 V", (10.5, 16.6): "GRILLE", (16.0, 24.8): "DRAIN"}.items():
        x, y = X(c, r)
        o.append(lab(x, y, s, 10, weight=700))
    xa, ya = X(14.6, 3.0)
    o.append(lab(xa, ya + 4, "LED", 9.5, "end", "#f6a6d6", 700))
    for ref, c1, c2 in (("MP1584 OUT", 2, 4), ("MP1584 IN", 6, 8), ("J2", 10, 12), ("J6", 14, 16)):
        xa, ya = X(c1, 29.3)
        xb, _ = X(c2, 29.3)
        fill = "#c99a00" if ref.startswith("MP") else "currentColor"
        o.append(f'<text x="{(xa + xb) / 2}" y="{ya + 4}" text-anchor="middle" font-size="11" font-weight="700" fill="{fill}">{ref}</text>')
    xa, ya = X(1, 0.0)
    o.append(f'<text x="{xa}" y="{ya}" text-anchor="middle" font-size="11" font-weight="700" fill="currentColor">JG</text>')
    xa, ya = X(13, 0.0)
    o.append(f'<text x="{xa}" y="{ya}" text-anchor="middle" font-size="11" font-weight="700" fill="currentColor">JD</text>')
    for (c, r), s in {(13, 23.0): "D1", (15.0, 18.3): "Q1", (11.0, 22.2): "C1", (2.6, 21.3): "C2",
                      (5, 1.55): "R30", (5, 2.55): "R31", (5, 3.55): "R32", (5, 4.55): "R33", (5, 5.55): "R34", (5, 6.55): "R35", (5, 7.55): "R36", (5, 8.55): "R37", (5, 11.55): "R1", (5, 15.55): "R2"}.items():
        x, y = X(c, r)
        o.append(lab(x, y + 4, s, 9.5, fill="#cfd8dc"))
    return o


if __name__ == "__main__":
    e = check()
    print("\n".join(e) or "contrôle OK")
    print(joints())
