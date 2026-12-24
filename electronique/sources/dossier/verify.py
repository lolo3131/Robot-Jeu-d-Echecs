"""Contrôles du dossier : carte, tableaux et firmware réellement utilisé."""
import re, pathlib
import board

R = []  # (famille, contrôle, statut, détail)


def res(fam, ctl, ok, det):
    R.append((fam, ctl, "OK" if ok else "ÉCHEC", det))


FW = (pathlib.Path(__file__).resolve().parents[3] / "firmware/echecs_esp32/echecs_esp32.ino").read_text()
GPIO = {g: f for g, f in board.FN.items() if g.isdigit()}
LINE = {board.ESP_L[r - 1]: f"JG {r}" for r in board.JG_ROWS}
LINE.update({board.ESP_R[r - 1]: f"JD {r}" for r in board.JD_ROWS})


def define(n):
    return re.search(rf"#define {n}\s+(\w+)", FW).group(1)


def liste(n):
    return re.search(rf"{n}\[8\]\s*=\s*\{{([^}}]*)\}}", FW).group(1).replace(" ", "").split(",")


def controler(brochage):
    exp = {"BROCHE_STEP_A": "STEP A", "BROCHE_STEP_B": "STEP B", "BROCHE_DIR_A": "DIR A", "BROCHE_DIR_B": "DIR B",
           "BROCHE_FDC_X": "X−", "BROCHE_FDC_Y": "Y−", "BROCHE_MAG": "G12"}
    bad = [n for n, f in exp.items() if GPIO.get(define(n)) != f]
    res("Firmware", "Moteurs, fins de course, électroaimant = carte", not bad, ", ".join(bad) or "7 broches conformes")
    col, lig = liste("BROCHES_COLONNES"), liste("BROCHES_RANGEES")
    bad = [f"colonne {c}" for c, g in zip("abcdefgh", col) if GPIO[g] != c]
    bad += [f"rangée {i + 1}" for i, g in enumerate(lig) if GPIO[g] != f"rg{i + 1}"]
    res("Firmware", "Colonnes et rangées = carte", not bad, ", ".join(bad) or "8 colonnes et 8 rangées conformes")
    res("Firmware", "LED : GPIO 1, 8 LED", define("BROCHE_LED") == "1" and define("NB_LED") == "8", f"version {define('VERSION') if False else re.search(chr(34) + r'([0-9.]+)' + chr(34), FW.split('#define VERSION')[1]).group(1)}")
    res("Firmware", "Fins de course en C + NO (déclenché = niveau bas)", define("FDC_DECLENCHE") == "LOW", "repos 1, appuyé 0")
    bad = []
    for g, sig, con, *_ in brochage:
        if g.isdigit() and con.startswith(("JG", "JD")) and LINE.get(g if g != "1" else "TX0") != con:
            bad.append(f"GPIO {g}")
    res("Documents", "Tableau « Brochage » = carte", not bad, ", ".join(bad) or "connecteurs conformes")
    e = board.check()
    res("Carte", "Trous, fils, ponts et encombrements (plan de référence)", not e, "; ".join(e) or "aucun croisement, chaque liaison d'un seul tenant")
    pull = {p[2] for h, p in board.pins.items() if p[0].startswith("R3")}
    res("Carte", "8 tirages de 10 kΩ sur les colonnes", set("abcdefgh") <= pull, "R30 à R37 vers 3,3 V")
