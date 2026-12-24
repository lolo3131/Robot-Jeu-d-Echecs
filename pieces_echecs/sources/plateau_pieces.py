"""Plateau d'impression A1 mini (180 x 180) : un jeu d'une couleur (16 pieces), 3MF standard.
Usage : python3 plateau_pieces.py dossier_stl sortie.3mf     (dossier produit par pieces_echecs_art_deco.py ; numpy)
"""
import sys, os, zipfile
import numpy as np

PAS=36.0; CENTRE=90.0       # socles de 24 : 12 mm entre deux pieces
RANGEES=[['Pion']*4,        # devant
         ['Pion']*4,
         ['Tour','Cavalier','Fou','Roi'],
         ['Tour','Cavalier','Fou','Dame']]     # fond

def lire_stl(chemin):
    raw=open(chemin,'rb').read(); k=int(np.frombuffer(raw,np.uint32,1,80)[0]); assert len(raw)==84+50*k
    t=np.frombuffer(raw,np.dtype([('n','<f4',3),('v','<f4',(3,3)),('a','<u2')]),k,84)['v']
    v,inv=np.unique(t.reshape(-1,3),axis=0,return_inverse=True)
    return v, inv.reshape(-1,3)

def positions():
    return [(nom,CENTRE+(i-1.5)*PAS,CENTRE+(j-1.5)*PAS) for j,r in enumerate(RANGEES) for i,nom in enumerate(r)]

def ecrire_3mf(dossier,sortie):
    noms=list(dict.fromkeys(n for n,_,_ in positions()))
    ids={n:k+1 for k,n in enumerate(noms)}
    objets=[]
    for n in noms:
        v,f=lire_stl(os.path.join(dossier,n+'.stl'))
        sommets=''.join('<vertex x="%.9g" y="%.9g" z="%.9g"/>'%tuple(p) for p in v.tolist())
        tris=''.join('<triangle v1="%d" v2="%d" v3="%d"/>'%tuple(t) for t in f.tolist())
        objets.append(f'<object id="{ids[n]}" name="{n}" type="model"><mesh><vertices>{sommets}</vertices><triangles>{tris}</triangles></mesh></object>')
    items=''.join(f'<item objectid="{ids[n]}" transform="1 0 0 0 1 0 0 0 1 {x:g} {y:g} 0"/>' for n,x,y in positions())
    modele=('<?xml version="1.0" encoding="UTF-8"?>\n'
            '<model unit="millimeter" xml:lang="fr-FR" xmlns="http://schemas.microsoft.com/3dmanufacturing/core/2015/02">'
            f'<resources>{"".join(objets)}</resources><build>{items}</build></model>')
    types=('<?xml version="1.0" encoding="UTF-8"?>\n<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
           '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
           '<Default Extension="model" ContentType="application/vnd.ms-package.3dmanufacturing-3dmodel+xml"/></Types>')
    rels=('<?xml version="1.0" encoding="UTF-8"?>\n<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
          '<Relationship Target="/3D/3dmodel.model" Id="rel0" Type="http://schemas.microsoft.com/3dmanufacturing/2013/01/3dmodel"/></Relationships>')
    with zipfile.ZipFile(sortie,'w',zipfile.ZIP_DEFLATED) as z:
        z.writestr('[Content_Types].xml',types); z.writestr('_rels/.rels',rels); z.writestr('3D/3dmodel.model',modele)

if __name__=='__main__':
    ecrire_3mf(sys.argv[1],sys.argv[2])
