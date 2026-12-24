import json, base64, numpy as np, trimesh, os, zipfile, io
GEO = 'plt/geo'
BED, MARGE, ECART = 180.0, 6.0, 4.0


def charge(n):
    j = json.load(open(f'{GEO}/{n}.json'))
    v = np.frombuffer(base64.b64decode(j['p']), dtype='<f4').astype(np.float64).reshape(-1, 3)
    t = trimesh.Trimesh(v, np.arange(len(v)).reshape(-1, 3), process=True)
    t.apply_translation(-t.bounds[0])
    return t


def dims(t, rot):
    e = t.bounds[1] - t.bounds[0]
    return (e[1], e[0]) if rot else (e[0], e[1])


def ranger(liste, mesh):
    """Rangement en étagères (les plus hautes d'abord), rotation de 90° si besoin."""
    items = []
    for n, q in liste:
        items += [n] * q
    items.sort(key=lambda n: -max(dims(mesh[n], 0)))
    poses, x, y, h = [], MARGE, MARGE, 0.0
    for n in items:
        ok = False
        for rot in ((0, 1) if dims(mesh[n], 0)[1] <= dims(mesh[n], 0)[0] else (1, 0)):
            w, d = dims(mesh[n], rot)
            if x + w <= BED - MARGE:
                poses.append([n, round(x, 1), round(y, 1), rot]); x += w + ECART; h = max(h, d); ok = True; break
        if not ok:
            y += h + ECART; x, h = MARGE, 0.0
            w, d = dims(mesh[n], 0)
            rot = 0
            if w > BED - 2 * MARGE:
                rot = 1; w, d = dims(mesh[n], 1)
            poses.append([n, round(x, 1), round(y, 1), rot]); x += w + ECART; h = max(h, d)
    assert y + h <= BED - MARGE + 0.01, ('déborde', y + h)
    return poses


def scene(poses, mesh):
    s = trimesh.Scene(); vol = 0
    for i, (n, x, y, rot) in enumerate(poses):
        m = mesh[n].copy()
        if rot:                                   # comme la page : rotation +90° autour de z, puis décalage de la largeur
            ey = m.bounds[1][1] - m.bounds[0][1]
            m.apply_transform(trimesh.transformations.rotation_matrix(np.pi / 2, [0, 0, 1]))
            m.apply_translation([ey, 0, 0])
            m.apply_translation(-np.array([m.bounds[0][0] - 0, m.bounds[0][1], 0]) + np.array([0, 0, 0]))
        m.apply_translation([x, y, 0])
        vol += m.volume
        s.add_geometry(m, node_name=f'{n}_{i + 1}', geom_name=f'{n}_{i + 1}')
    b = s.bounds
    assert b[0][0] >= 0 and b[0][1] >= 0 and b[1][0] <= BED and b[1][1] <= BED, b
    return s, round(vol / 1000, 1)
