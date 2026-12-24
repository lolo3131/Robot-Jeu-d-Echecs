"""La page HTML du dossier, telle que gen.py la compose, sans écrire le PDF."""
import pathlib

_src = (pathlib.Path(__file__).with_name("gen.py")).read_text().split("out = pathlib.Path(__file__)")[0]
_g = {"__file__": str(pathlib.Path(__file__).with_name("gen.py")), "__name__": "gen_page"}
exec(compile(_src, "gen.py", "exec"), _g)
page = _g["page"]
