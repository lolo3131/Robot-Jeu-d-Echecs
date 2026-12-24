"""Aides SVG communes aux feuilles du dossier."""
import html

COL = {
    "P19": "#d0312d", "GND": "#6d7378", "P5": "#c99a00", "3V3": "#e07b12", "SIG": "#2f6fd6",
    "FDC": "#8e5bd6", "GATE": "#2e9e5b", "DRN": "#8a5a2b", "MAT": "#3d6a8a", "BR": "#1aa6b7",
    "MOT": "#444b52", "LED": "#c2378a",
}


class S:
    def __init__(self, w, h, label):
        self.w, self.h, self.o = w, h, []
        self.label = label

    def add(self, s):
        self.o.append(s)

    def t(self, x, y, s, size=12, anchor="start", weight=400, fill="currentColor", italic=False, halo=False):
        st = ' font-style="italic"' if italic else ""
        hl = ' stroke="var(--paper)" stroke-width="3.2" paint-order="stroke"' if halo else ""
        self.o.append(f'<text x="{x:.1f}" y="{y:.1f}" font-size="{size}" text-anchor="{anchor}" font-weight="{weight}" fill="{fill}"{st}{hl}>{html.escape(str(s))}</text>')

    def line(self, pts, color="currentColor", w=2, dash=None, cap="round"):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        p = " ".join(f"{x:.1f},{y:.1f}" for x, y in pts)
        self.o.append(f'<polyline points="{p}" fill="none" stroke="{color}" stroke-width="{w}" stroke-linejoin="round" stroke-linecap="{cap}"{d}/>')

    def rect(self, x, y, w, h, stroke="currentColor", fill="none", sw=1.8, rx=4, dash=None, op=None):
        d = f' stroke-dasharray="{dash}"' if dash else ""
        fo = f' fill-opacity="{op}"' if op is not None else ""
        self.o.append(f'<rect x="{x:.1f}" y="{y:.1f}" width="{w:.1f}" height="{h:.1f}" rx="{rx}" fill="{fill}"{fo} stroke="{stroke}" stroke-width="{sw}"{d}/>')

    def circ(self, x, y, r, stroke="currentColor", fill="none", sw=1.6):
        self.o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"/>')

    def dot(self, x, y, color="currentColor", r=3.6):
        self.o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{r}" fill="{color}"/>')

    def pin(self, x, y, name="", side="R", size=11, color="currentColor"):
        self.o.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="3.3" fill="var(--paper)" stroke="{color}" stroke-width="1.6"/>')
        if not name:
            return
        if side == "R":
            self.t(x + 8, y + 4, name, size)
        elif side == "L":
            self.t(x - 8, y + 4, name, size, "end")
        elif side == "B":
            self.t(x, y + 17, name, size, "middle")
        elif side == "T":
            self.t(x, y - 9, name, size, "middle")

    def box(self, x, y, w, h, title="", sub="", dash=None, fill="var(--card)"):
        self.rect(x, y, w, h, fill=fill, sw=2, rx=8, dash=dash)
        if title:
            self.t(x + 10, y + 20, title, 14, weight=700)
        if sub:
            self.t(x + 10, y + 36, sub, 11, fill="var(--soft)")

    # ---------------- symboles
    def res(self, x1, y1, x2, y2, label="", color="currentColor", lpos=None):
        """Résistance entre 2 points alignés (horizontaux ou verticaux)."""
        if y1 == y2:
            m = (x1 + x2) / 2
            self.line([(x1, y1), (m - 16, y1)], color, 1.8)
            self.line([(m + 16, y1), (x2, y2)], color, 1.8)
            self.rect(m - 16, y1 - 6, 32, 12, stroke="currentColor", fill="var(--paper)", sw=1.7, rx=1)
            if label:
                self.t(m, (lpos or (y1 - 11)), label, 11, "middle")
        else:
            m = (y1 + y2) / 2
            self.line([(x1, y1), (x1, m - 16)], color, 1.8)
            self.line([(x1, m + 16), (x2, y2)], color, 1.8)
            self.rect(x1 - 6, m - 16, 12, 32, stroke="currentColor", fill="var(--paper)", sw=1.7, rx=1)
            if label:
                self.t(x1 + 11, m + 4, label, 11)

    def cap(self, x, y1, y2, label="", pol=True):
        m = (y1 + y2) / 2
        self.line([(x, y1), (x, m - 4)], "currentColor", 1.6)
        self.line([(x, m + 4), (x, y2)], "currentColor", 1.6)
        self.add(f'<line x1="{x - 13}" y1="{m - 4}" x2="{x + 13}" y2="{m - 4}" stroke="currentColor" stroke-width="2.6"/>')
        if pol:
            self.add(f'<path d="M{x - 13} {m + 8} Q{x} {m + 1} {x + 13} {m + 8}" fill="none" stroke="currentColor" stroke-width="2.6"/>')
            self.t(x - 18, m - 6, "+", 11, "end")
        else:
            self.add(f'<line x1="{x - 13}" y1="{m + 4}" x2="{x + 13}" y2="{m + 4}" stroke="currentColor" stroke-width="2.6"/>')
        if label:
            self.t(x + 17, m + 4, label, 11)

    def diode(self, x, y1, y2, label="", up=False, color="currentColor", size=9):
        """Diode verticale ; cathode en bas (up=False) ou en haut (up=True)."""
        m = (y1 + y2) / 2
        a, k = (m - size, m + size) if not up else (m + size, m - size)
        self.line([(x, y1), (x, min(a, k))], color, 1.6)
        self.line([(x, max(a, k)), (x, y2)], color, 1.6)
        self.add(f'<path d="M{x - size} {a} L{x + size} {a} L{x} {k} Z" fill="currentColor"/>')
        self.add(f'<line x1="{x - size}" y1="{k}" x2="{x + size}" y2="{k}" stroke="currentColor" stroke-width="2.2"/>')
        if label:
            self.t(x + size + 6, m + 4, label, 11)

    def diode_h(self, x1, x2, y, label="", right=True, size=8):
        m = (x1 + x2) / 2
        a, k = (m - size, m + size) if right else (m + size, m - size)
        self.line([(x1, y), (min(a, k), y)], "currentColor", 1.6)
        self.line([(max(a, k), y), (x2, y)], "currentColor", 1.6)
        self.add(f'<path d="M{a} {y - size} L{a} {y + size} L{k} {y} Z" fill="currentColor"/>')
        self.add(f'<line x1="{k}" y1="{y - size}" x2="{k}" y2="{y + size}" stroke="currentColor" stroke-width="2.2"/>')
        if label:
            self.t(m, y - size - 5, label, 11, "middle")

    def gnd(self, x, y, color="currentColor"):
        self.line([(x, y), (x, y + 8)], color, 1.8)
        for k, w in enumerate((12, 8, 4)):
            self.add(f'<line x1="{x - w}" y1="{y + 8 + k * 4}" x2="{x + w}" y2="{y + 8 + k * 4}" stroke="{color}" stroke-width="1.8"/>')

    def switch(self, x1, x2, y, label=""):
        self.dot(x1, y, r=3.2)
        self.dot(x2, y, r=3.2)
        self.add(f'<line x1="{x1}" y1="{y}" x2="{x2 - 4}" y2="{y - 14}" stroke="currentColor" stroke-width="2.2"/>')
        if label:
            self.t((x1 + x2) / 2, y - 20, label, 11, "middle", 600)

    def switch_nc(self, x1, x2, y, label="", tags=True):
        """Micro-rupteur à levier câblé C + NC : lame au repos sur le contact NC (fermé), contact NO laissé libre."""
        self.dot(x1, y, r=3.2)
        self.dot(x2, y, r=3.2)
        self.add(f'<line x1="{x1}" y1="{y}" x2="{x2 + 4}" y2="{y + 6}" stroke="currentColor" stroke-width="2.2"/>')
        self.add(f'<line x1="{x2}" y1="{y}" x2="{x2}" y2="{y + 7}" stroke="currentColor" stroke-width="2.2"/>')
        self.add(f'<circle cx="{x2}" cy="{y - 14}" r="3" fill="var(--paper)" stroke="currentColor" stroke-width="1.4"/>')
        if tags:
            self.t(x1, y + 16, "C", 9, "middle", fill="var(--soft)")
            self.t(x2 + 7, y + 16, "NC", 9, "start", fill="var(--soft)")
            self.t(x2 + 7, y - 11, "NO libre", 9, "start", fill="var(--soft)")
        if label:
            self.t((x1 + x2) / 2, y - 22, label, 11, "middle", 600)

    def fuse(self, x1, x2, y, label=""):
        m = (x1 + x2) / 2
        self.rect(m - 18, y - 7, 36, 14, sw=1.8, rx=2, fill="var(--paper)")
        self.line([(m - 18, y), (m + 18, y)], "currentColor", 1.2)
        if label:
            self.t(m, y - 12, label, 11, "middle", 600)

    def mosfet(self, x, y, lab="Q1"):
        """MOSFET N : grille à gauche (x-30,y), drain en haut (x+14,y-34), source en bas (x+14,y+34)."""
        self.line([(x - 30, y), (x - 8, y)], "currentColor", 1.8)
        self.add(f'<line x1="{x - 8}" y1="{y - 16}" x2="{x - 8}" y2="{y + 16}" stroke="currentColor" stroke-width="2.4"/>')
        for dy in (-12, 0, 12):
            self.add(f'<line x1="{x - 2}" y1="{y + dy - 5}" x2="{x - 2}" y2="{y + dy + 5}" stroke="currentColor" stroke-width="2.4"/>')
        self.line([(x - 2, y - 12), (x + 14, y - 12), (x + 14, y - 34)], "currentColor", 1.8)
        self.line([(x - 2, y + 12), (x + 14, y + 12), (x + 14, y + 34)], "currentColor", 1.8)
        self.line([(x - 2, y), (x + 14, y), (x + 14, y + 12)], "currentColor", 1.8)
        self.add(f'<path d="M{x - 1} {y} L{x + 7} {y - 4} L{x + 7} {y + 4} Z" fill="currentColor"/>')
        self.t(x + 22, y + 4, lab, 12, weight=700)

    def coil(self, x, y1, y2, label=""):
        n = 4
        h = (y2 - y1 - 16) / n
        self.line([(x, y1), (x, y1 + 8)], "currentColor", 1.8)
        d = f"M{x} {y1 + 8}"
        for k in range(n):
            yy = y1 + 8 + k * h
            d += f" A{h / 2} {h / 2} 0 0 1 {x} {yy + h}"
        self.add(f'<path d="{d}" fill="none" stroke="currentColor" stroke-width="2"/>')
        self.line([(x, y2 - 8), (x, y2)], "currentColor", 1.8)
        if label:
            self.t(x + 16, (y1 + y2) / 2 + 4, label, 11)

    def reed(self, x1, x2, y, size=1.0):
        """Ampoule reed horizontale (contact ouvert dans une capsule)."""
        m = (x1 + x2) / 2
        w = 13 * size
        self.add(f'<rect x="{m - w}" y="{y - 5 * size}" width="{2 * w}" height="{10 * size}" rx="{5 * size}" fill="none" stroke="currentColor" stroke-width="1"/>')
        self.line([(x1, y), (m - 2.5 * size, y)], "currentColor", 1.3)
        self.line([(m + 2.5 * size, y + 2.5 * size), (x2, y)], "currentColor", 1.3)

    def led(self, x, y, w, h, name, sub="WS2812B"):
        """Bloc LED adressable : DIN à gauche, DOUT à droite, VDD en haut, GND en bas (milieux des côtés)."""
        self.rect(x, y, w, h, fill="var(--paper)", sw=1.8, rx=6)
        self.add(f'<circle cx="{x + w / 2:.1f}" cy="{y + h * 0.3:.1f}" r="{min(w, h) * 0.13:.1f}" fill="{COL["LED"]}" fill-opacity="0.22" stroke="{COL["LED"]}" stroke-width="1.4"/>')
        self.t(x + w / 2, y + h - 18, name, 12, "middle", 700)
        self.t(x + w / 2, y + h - 5, sub, 9.5, "middle", fill="var(--soft)")

    def motor(self, x, y, lab, sub=""):
        self.circ(x, y, 30, sw=2)
        self.t(x, y + 6, "M", 17, "middle", 700)
        self.t(x, y + 48, lab, 12, "middle", 700)
        if sub:
            self.t(x, y + 63, sub, 10.5, "middle", fill="var(--soft)")

    def svg(self, cls="d"):
        return (f'<svg class="{cls}" viewBox="0 0 {self.w} {self.h}" role="img" aria-label="{html.escape(self.label)}" '
                f'font-family="inherit">' + "".join(self.o) + "</svg>")

def _sw(self, x1, x2, y, label="", tags=True):
    """Micro-rupteur à levier câblé C + NO : ouvert au repos, fermé quand le levier est appuyé."""
    self.dot(x1, y, r=3.2)
    self.dot(x2, y, r=3.2)
    self.add(f'<line x1="{x1}" y1="{y}" x2="{x2 + 4}" y2="{y - 13}" stroke="currentColor" stroke-width="2.2"/>')
    if tags:
        self.t(x1, y + 16, "C", 9, "middle", fill="var(--soft)")
        self.t(x2, y + 16, "NO", 9, "middle", fill="var(--soft)")
    if label:
        self.t((x1 + x2) / 2, y - 22, label, 11, "middle", 600)


S.switch_no = _sw
