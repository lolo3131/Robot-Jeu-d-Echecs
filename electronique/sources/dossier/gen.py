#!/usr/bin/env python3
"""Dossier de câblage ECHECS V1. Usage : python3 gen.py  (écrit electronique/electronique.pdf)."""
import html
import pathlib
import re
import shutil

from playwright.sync_api import sync_playwright

import board
import sheets
import verify

e = html.escape

def table(head, rows, cls="stack"):
    h = "".join(f"<th>{e(x)}</th>" for x in head)
    b = "".join("<tr>" + "".join(f"<td>{c}</td>" for c in r) + "</tr>" for r in rows)
    return f'<div class="scroll"><table class="{cls}"><thead><tr>{h}</tr></thead><tbody>{b}</tbody></table></div>'



brochage = [
    ("26", "colonne a", "JG 9"), ("25", "colonne b", "JG 8"), ("33", "colonne c", "JG 7"), ("32", "colonne d", "JG 6"),
    ("35", "colonne e", "JG 5"), ("34", "colonne f", "JG 4"), ("39", "colonne g", "JG 3"), ("36", "colonne h", "JG 2"),
    ("21", "rangée 1", "JD 5"), ("19", "rangée 2", "JD 6"), ("18", "rangée 3", "JD 7"), ("5", "rangée 4", "JD 8"),
    ("17", "rangée 5", "JD 9"), ("16", "rangée 6", "JD 10"), ("4", "rangée 7", "JD 11"), ("2", "rangée 8", "JD 12"),
    ("23", "STEP A → X.STEP du shield", "JD 1"), ("22", "STEP B → Y.STEP du shield", "JD 2"),
    ("13", "DIR A → X.DIR du shield", "JG 13"), ("15", "DIR B → Y.DIR du shield", "JD 13"),
    ("27", "fin de course X− ← X+ du shield", "JG 10"), ("14", "fin de course Y− ← Y+ du shield", "JG 11"),
    ("12", "PWM électroaimant (R1, sur la carte)", "carte"), ("1", "données des LED (TX0)", "JD 3"),
    ("GND", "masse → GND du shield", "JD 14"), ("3V3", "3,3 V → « 5V » du shield et tirages", "JD 15"),
    ("VIN", "+5 V du MP1584", "carte"),
]

connecteurs = [
    ("Nappe colonnes", "JG 2 à 9", "a sur la ligne 9 … h sur la ligne 2"),
    ("Nappe rangées", "JD 5 à 12", "rangée 1 sur la ligne 5 (fil rouge côté antenne) … rangée 8 sur la ligne 12"),
    ("Shield, côté moteur", "JD 1, 2, 13, 14, 15", "X.STEP, Y.STEP, Y.DIR, GND, « 5V »"),
    ("Shield et fins de course", "JG 10, 11, 13", "boîtier commun : X+, Y+, X.DIR (ne pas confondre avec la ligne 12, l'électroaimant)"),
    ("Données des LED", "JD 3", "fil vers R3 puis DIN de la LED 1"),
    ("J2", "bornier", "bus ≈ 17 V et masse ; vers VMOT du shield"),
    ("J6", "bornier", "électroaimant L1"),
    ("MP1584 IN", "trous (6, 27) et (8, 27)", "IN+ ← bus 17 V · IN− ← masse"),
    ("MP1584 OUT", "trous (2, 27) et (4, 27)", "OUT+ → VIN, et les LED à travers D2 · OUT− → masse"),
    ("Embase X− du shield", "micro-rupteur sur le chariot", "NO → S, C → masse"),
    ("Embase Y− du shield", "micro-rupteur sur le pied avant gauche", "NO → S, C → masse"),
]

complete = [
    ("PS1", "Bloc Dell HA90PM180, 19,5 V 4,62 A", "1"),
    ("J1", "Prise femelle Dell Ø 14, tenue par la bride imprimée bride_J1_v3 (2 vis M3 × 16)", "1"),
    ("F1", "Fusible 5 × 20 T 4 A et porte-fusible de ligne", "1"),
    ("S1", "Interrupteur à bascule KCD1", "1"),
    ("D3, D4, D5", "Diodes P600K en série", "3"),
    ("U1", "ESP32 WROOM-32D, 30 broches, sur 2 barrettes femelles 1 × 15", "1"),
    ("U4", "Abaisseur MP1584EN, 5 V fixe", "1"),
    ("U5, U2, U3", "CNC shield V3 et 2 drivers DRV8825", "1 + 2"),
    ("MA, MB", "Moteurs NEMA17 plats", "2"),
    ("S2, S3", "Micro-rupteurs à levier", "2"),
    ("L1", "Électroaimant P25/20 12 V", "1"),
    ("LED 1 à 8", "Ruban WS2812B, 8 LED", "8"),
    ("D2, R3", "1N4148 sur le + des LED ; 330 Ω sur les données", "1 + 1"),
    ("Q1, D1", "IRLZ44N et SB5100", "1 + 1"),
    ("C1, C2", "330 µF 25 V et 100 µF 25 V", "1 + 1"),
    ("R30 à R37, R2", "10 kΩ (R34 à R37 ajoutées le 20/12)", "9"),
    ("R1", "220 Ω", "1"),
    ("JG, JD", "Barrettes mâles coudées", "2"),
    ("J2, J6", "Borniers à vis 2 pôles, pas de 5,08", "2"),
    ("RS, DS", "Ampoules reed et diodes 1N4148 (matrice)", "64 + 64"),
]

montage = [
    "Carte : plaque de 16 × 28 trous. Composants couchés d'abord (R30 à R37, R1, R2), puis les barrettes de l'ESP32, JG et JD, C1, C2, Q1, D1, J2 et J6.",
    "Abaisseur MP1584 : 4 fils soudés dans la carte, IN au bus 17 V, OUT au 5 V. Vérifier 5 V en sortie avant de brancher l'ESP32.",
    "Entrée : J1, F1, S1 puis D3, D4, D5 en chaîne, bagues vers J2. Environ 17 V sur J2.",
    "Shield : cavalier EN – GND, cavalier M2 sous chaque driver, Vref 0,35 V. Ne jamais brancher un moteur sous tension.",
    "Fins de course : fil de signal sur NO, masse sur C. Contrôle avec FDC? : 0 0 au repos, 1 quand le levier est appuyé.",
    "Retirer les pièces du plateau avant un téléversement par câble USB (GPIO 2, rangée 8, est une broche de démarrage).",
    "Essais dans l'ordre : LED, fins de course, moteurs, électroaimant, puis les 64 cases.",
]

codes = [
    ("Origine à faire ou perdue", "LED 1 et 2 respirent en orange"),
    ("Recherche de l'origine", "LED 1 puis LED 2 en vert ; vague verte à la réussite, rouge en cas d'échec"),
    ("Hors partie", "LED 1 et 2 : état ; LED 3 à 8 : jauge bleue de l'électroaimant"),
    ("En partie, trait", "LED 1 (Blancs) ou LED 8 (Noirs) : vert à toi, orange le robot bouge, rouge échec"),
    ("En partie, évaluation", "LED 2 à 7 : barre blanc / bleu"),
    ("Alerte capteur", "deux LED du camp clignotent en rouge"),
    ("Mise à jour par Bluetooth", "chenillard bleu sur les 8 LED"),
    ("Aucune connexion", "LED 1 et 2 : pulsation bleue lente"),
]

verify.controler(brochage)
VR = verify.R
nok = sum(1 for r in VR if r[2] == "OK")
VTAB = table(["Statut", "Famille", "Contrôle", "Détail"], [(("✔ " if r[2] == "OK" else "⚠ ") + r[2], e(r[0]), e(r[1]), e(r[3])) for r in VR])
n_pins, n_anc, n_every = board.joints()
VERSION = re.search(r'#define VERSION "([^"]+)"', verify.FW).group(1)


def feuille(i, n, titre, contenu):
    return f'<section class="sheet" id="{i}"><h2><span class="n">{n}</span>{titre}</h2>{contenu}</section>'


def fig(svg):
    return f"<figure>{svg}</figure>"


feuilles = [
    ("connectique", "Connectique", fig(sheets.modules())),
    ("carte", "Carte de jonction : implantation",
     "<p>Colonne 1 à gauche et ligne 1 en haut vu de dessus ; la vue de dessous est retournée, comme quand on soude. Le plan fait foi pour les liaisons : sur la carte réelle, certaines pièces sont placées autrement (résistances debout, D1 côté soudures).</p>"
     f'<div class="duo"><div class="bloc"><h3>Dessus : composants</h3>{fig(board.draw(False))}</div><div class="bloc"><h3>Dessous : soudures</h3>{fig(board.draw(True))}</div></div>'),
    ("alim", "Alimentation et masses", "<p>19,5 V du bloc, fusible, interrupteur, 3 diodes : bus ≈ 17 V pour les moteurs, l'électroaimant et l'abaisseur 5 V.</p>" + fig(sheets.alim())),
    ("moteurs", "Moteurs et fins de course", fig(sheets.moteurs())),
    ("aimant", "Électroaimant", fig(sheets.aimant())),
    ("matrice", "Détecteurs : matrice 8 × 8", "<p>Une ampoule reed et une diode sous chaque case. Les 8 colonnes ont un tirage de 10 kΩ au 3,3 V.</p>" + fig(sheets.matrice())),
    ("leds", "LED", fig(sheets.leds()) + "<h3>Signification</h3>" + table(["Situation", "LED"], codes)),
    ("brochage", "Brochage et raccordements", "<h3>ESP32</h3>" + table(["GPIO", "Signal", "Connecteur"], brochage) + "<h3>Raccordements</h3>" + table(["Liaison", "Où", "Détail"], connecteurs)),
    ("liste", "Composants et montage", table(["Repère", "Désignation", "Qté"], complete) + "<h3>Montage et essais</h3><ol>" + "".join(f"<li>{e(t)}</li>" for t in montage) + "</ol>"),
    ("verif", "Vérification", f"<p>{nok} contrôles conformes sur {len(VR)}, comparés au firmware {VERSION}.</p>" + VTAB),
]

nav = "".join(f'<a href="#{i}">{k} · {e(t)}</a>' for k, (i, t, _) in enumerate(feuilles, 1))
corps = "".join(feuille(i, k, t, c) for k, (i, t, c) in enumerate(feuilles, 1))
page = f"""<!DOCTYPE html><html lang="fr" data-theme="light"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Électronique ECHECS V1</title>
<style>
/* VOICE : dossier technique d'atelier, précis et calme.
   IDEA : une liasse de plans d'électronique, feuilles numérotées avec cartouche.
   PICTURE : le schéma de connectique par module, en tête, à pleine largeur.
   COLOUR and TYPE : papier blanc, encre noire, couleurs des fils (rouge bus, gris masse, violet fins de course) ; Sofia Sans Condensed + Instrument Sans.
   LAYOUT : bandeau titre et chiffres clés, puis feuilles pleine largeur, tableaux en bas. */
:root{{color-scheme:light dark;--bg:light-dark(#f3f1ec,#141413);--paper:light-dark(#ffffff,#1d1d1c);--card:light-dark(#fbfaf7,#232322);--ink:light-dark(#1d1d1b,#ecebe6);--soft:light-dark(#66645d,#a8a69e);--line:light-dark(#d9d6cc,#3a3936);--acc:#d0312d}}
:root[data-theme=light]{{color-scheme:light}}:root[data-theme=dark]{{color-scheme:dark}}
*{{box-sizing:border-box;min-width:0}}
body{{margin:0;background:var(--bg);color:var(--ink);font:16px/1.55 "Instrument Sans",system-ui,sans-serif;overflow-x:clip}}
header{{background:var(--paper);border-bottom:1px solid var(--line);padding:clamp(22px,3.5vw,44px) max(4vw,16px) 18px}}
h1{{font-family:"Sofia Sans Condensed",sans-serif;font-weight:800;font-size:clamp(32px,4.4vw,50px);line-height:1.05;margin:0 0 10px;text-wrap:balance;max-width:26ch}}
.lead{{max-width:72ch;margin:0 0 18px;color:var(--soft)}}
.kpi{{display:grid;grid-template-columns:repeat(auto-fit,minmax(200px,1fr));gap:1px;background:var(--line);border:1px solid var(--line);margin:0 0 6px}}
.kpi div{{background:var(--paper);padding:12px 16px}}
.kpi b{{display:block;font-family:"Sofia Sans Condensed",sans-serif;font-size:clamp(26px,3vw,34px);line-height:1.1;white-space:nowrap}}
.kpi span{{font-size:14px;color:var(--soft)}}
nav{{position:sticky;top:0;z-index:5;background:var(--paper);border-bottom:1px solid var(--line);display:flex;gap:4px 18px;flex-wrap:wrap;padding:8px max(4vw,16px);font-size:14px}}
nav a{{color:var(--ink);text-decoration:none;padding:6px 0;border-bottom:2px solid transparent}}nav a:hover,nav a:focus-visible{{border-color:var(--acc);outline:none}}
.sheet{{background:var(--paper);margin:22px max(2vw,10px);border:1px solid var(--line);padding:clamp(16px,2.4vw,30px)}}
.sheet h2{{font-family:"Sofia Sans Condensed",sans-serif;font-weight:800;font-size:clamp(24px,2.6vw,32px);line-height:1.1;margin:0 0 8px;display:flex;gap:14px;align-items:baseline}}
.sheet h2 .n{{font-size:15px;font-weight:600;background:var(--ink);padding:2px 9px;color:var(--paper)}}
.sheet h3{{font-size:17px;margin:22px 0 8px}}
.sheet>p,.sheet li{{max-width:78ch}}
figure{{margin:12px 0;overflow-x:auto;border:1px solid var(--line);background:var(--paper)}}
figure svg.d{{display:block;width:100%;height:auto;min-width:980px;color:var(--ink)}}
.duo{{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,600px),1fr));gap:14px}}
.duo figure svg.d{{min-width:600px;max-width:760px;margin:auto}}
.duo h3{{margin:6px 0}}
.leg{{display:flex;flex-wrap:wrap;gap:6px 18px;font-size:14px;margin:8px 0}}
.leg i{{display:inline-block;width:26px;height:6px;margin-right:7px;vertical-align:3px;border:1px solid #0003}}
.note{{font-size:14px;color:var(--soft)}}
.warn{{border-left:4px solid var(--acc);padding:8px 14px;background:var(--card);max-width:86ch;margin:12px 0}}
.warn ul{{margin:6px 0 0;padding-left:20px}}
table{{border-collapse:collapse;width:100%;font-size:14px}}
th,td{{border-bottom:1px solid var(--line);padding:6px 10px;text-align:left;vertical-align:top}}
th{{font-weight:600;background:var(--card)}}
td:first-child{{font-weight:600;white-space:nowrap}}
pre{{background:var(--card);border:1px solid var(--line);padding:14px;font-size:13.5px;overflow-x:auto}}
.cp{{font:inherit;font-size:14px;padding:8px 14px;min-height:40px;border:1px solid var(--line);background:var(--paper);color:var(--ink);cursor:pointer}}
.cp:focus-visible{{outline:2px solid var(--acc)}}
ol li{{margin:5px 0}}
pre,.scroll{{overflow-x:auto}}html{{scroll-padding-top:60px}}
footer{{padding:10px max(4vw,16px) 40px;font-size:13px;color:var(--soft)}}
@media(max-width:600px){{table{{font-size:13px}}.stack thead{{display:none}}.stack tr{{display:grid;padding-block:10px}}.stack td{{display:flow-root;border:0;padding:3px 0;padding-inline-start:8em;text-align:start;white-space:normal}}.stack td::before{{content:attr(data-l);float:inline-start;width:7.5em;margin-inline-start:-8em;white-space:normal;color:var(--soft);font-weight:400}}.stack td:empty{{display:none}}}}

@page{{size:A4 landscape;margin:10mm}}
@media print{{
:root{{color-scheme:light}}
body{{background:#fff;font-size:12px}}
nav,.cp{{display:none}}
.sheet{{margin:0;border:0;padding:0 0 6px;break-before:page}}
.sheet h2,.sheet h3{{break-after:avoid}}
figure,.duo figure,tr,.warn,pre,li,.kpi,.bloc{{break-inside:avoid}}
figure{{border:0;overflow:visible;margin:4px 0}}
figure svg.d,.duo figure svg.d{{min-width:0;width:auto;max-width:100%;height:auto;max-height:158mm;margin:auto}}
.duo{{display:block}}
.duo .bloc{{break-before:page}}
.duo .bloc:first-child{{break-before:auto}}
.duo .bloc svg.d{{max-height:150mm}}
.scroll{{overflow:visible}}
}}
</style></head><body>
<header id="synthese">
<h1>Échiquier ECHECS V1 : dossier de câblage</h1>
<p class="lead">La machine telle qu'elle est montée au 23/12/2026 : abaisseur 5 V MP1584, câblage de l'ESP32 « 8 et 8 », 8 LED, fins de course en C + NO, firmware {VERSION}.</p>
<div class="kpi">
<div><b>≈ 17 V</b><span>moteurs et électroaimant</span></div>
<div><b>5 V</b><span>ESP32 et LED (MP1584)</span></div>
<div><b>68 %</b><span>plafond de PWM de l'électroaimant</span></div>
<div><b>64</b><span>cases détectées</span></div>
</div>
</header>
<nav class="scroll">{nav}</nav>
{corps}
</body></html>"""
out = pathlib.Path(__file__).resolve().parents[2] / "electronique.pdf"
with sync_playwright() as p:
    b = p.chromium.launch(executable_path=shutil.which("google-chrome"))
    pg = b.new_page()
    pg.set_content(page, wait_until="load")
    pg.pdf(path=str(out), prefer_css_page_size=True, print_background=True)
    b.close()
print("ok", out, [r for r in VR if r[2] != "OK"])
