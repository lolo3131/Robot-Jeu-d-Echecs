#!/usr/bin/env python3
"""Version anglaise (US) du dossier et des schémas. Usage : python3 en.py (après gen.py, textes dans en.json)."""
import glob
import json
import pathlib
import shutil

from playwright.sync_api import sync_playwright

ICI = pathlib.Path(__file__).resolve().parent
RACINE = ICI.parents[2]
T = json.loads((ICI / "en.json").read_text())

# traduit les nœuds texte ; resserre les textes SVG devenus plus larges que l'original
JS = r"""(T) => {
  const larg = new Map();
  document.querySelectorAll('text').forEach(t => larg.set(t, t.getComputedTextLength()));
  const manque = [];
  const w = document.createTreeWalker(document.documentElement, NodeFilter.SHOW_TEXT);
  for (let n; (n = w.nextNode());) {
    if (n.parentElement.closest('style,script')) continue;
    const s = n.nodeValue.trim();
    if (s in T) n.nodeValue = n.nodeValue.replace(s, T[s]);
    n.nodeValue = n.nodeValue.replace(/(\d),(\d)/g, '$1.$2');
  }
  larg.forEach((l, t) => {
    if (l > 0 && t.getComputedTextLength() > l * 1.3) {
      const cible = [t, ...t.querySelectorAll('tspan')];
      if (cible.length === 1) { t.setAttribute('textLength', l * 1.3); t.setAttribute('lengthAdjust', 'spacingAndGlyphs'); }
    }
  });
}"""

import gen_page

with sync_playwright() as p:
    b = p.chromium.launch(executable_path=shutil.which("google-chrome"))
    pg = b.new_page()
    pg.set_content(gen_page.page, wait_until="load")
    pg.evaluate(JS, T)
    pg.pdf(path=str(RACINE / "electronique" / "electronique_en.pdf"), prefer_css_page_size=True, print_background=True)
    sortie = RACINE / "docs" / "schemas" / "en"
    sortie.mkdir(exist_ok=True)
    for f in sorted(glob.glob(str(RACINE / "docs" / "schemas" / "*.svg"))):
        pg.goto(pathlib.Path(f).as_uri())
        pg.evaluate(JS, T)
        xml = pg.evaluate("new XMLSerializer().serializeToString(document.documentElement)")
        (sortie / pathlib.Path(f).name).write_text(xml)
    b.close()
print("ok")
