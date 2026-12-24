import sys, time, numpy as np
sys.path.insert(0, '.')
from manifold3d import Manifold, Mesh
import baguettes_art_deco as b, coins_pinces_sablier as sab
b.L = float(sys.argv[1]) if len(sys.argv) > 1 else 152.0      # baguette pince-pince : (330 - 26) / 2
def charge(n):
    d = np.load(f'/home/claude/baguette/{n}.npz')
    return Manifold(Mesh(vert_properties=d['v'].astype(np.float32), tri_verts=d['f'].astype(np.uint32)))
pl = lambda m: m.translate([-sab.END_P/2, 0, -sab.H])
pr = lambda m: m.translate([b.L + sab.END_P/2, 0, -sab.H])
pg, pd_ = pl(charge('pince_lap')), pr(charge('pince_lap'))
t0 = time.time()
m = b.baguette((pg, pd_)); print('final L', b.L, round(m.volume(),1), [round(v,3) for v in m.bounding_box()], m.status(), 'genus', m.genus(), 'corps', len(m.decompose()), round(time.time()-t0,1), 's', flush=True)
pgd, pdd = pl(charge('pince_deco')), pr(charge('pince_deco'))
print('interf pince lap g/d', round((m ^ pg).volume(),4), round((m ^ pd_).volume(),4), '| pince deco g/d', round((m ^ pgd).volume(),4), round((m ^ pdd).volume(),4), '| bois', round((m ^ b.bois()).volume(),4))
ms = b.symetrique(m)
print('symétrie : delta volume', round((m ^ ms).volume() - m.volume(),3), 'diff', round((m - ms).volume(),3), round((ms - m).volume(),3))
g = m.to_mesh(); np.savez('/home/claude/baguette/bag_pp.npz', v=np.array(g.vert_properties)[:, :3], f=np.array(g.tri_verts))
m = m - Manifold.cube([400, 3, 50]).translate([-100, 5.36, -20])        # écarte un sommet isolé à 0,2 mm au-delà du chapeau
g = m.to_mesh(); np.savez(f'/home/claude/baguette/bag_pp_{int(round(b.L*10))}.npz', v=np.array(g.vert_properties)[:, :3], f=np.array(g.tri_verts))
b.ecrire_stl(b.a_plat(m), f'/home/claude/out/baguette art deco pince a pince {b.L:g} mm.stl')
