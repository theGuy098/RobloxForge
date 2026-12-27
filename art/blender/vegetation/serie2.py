"""Série des arbres à petites feuilles, versions posées sans script (moyen, loin) : python serie2.py <lot> [apercu.jpg]

Un GLB par lot, sans os, feuillage et troncs ; `<essence>_<forme>` avec forme a, b (adultes) ou j (jeune).
Contrôle chiffré affiché : triangles, hauteur, taille d'une feuille en studs ; arrêt si une borne est dépassée.
"""
import os
import sys

import plantes_gen as g

LOTS = {
    "1": ["erable", "chene", "chataignier", "orme"],
    "2": ["hetre", "frene", "bouleau", "saule"],
    "3": ["cerisier", "pommier", "noyer", "peuplier"],
}
DEUX = {"erable", "chene", "chataignier", "hetre", "frene", "bouleau"}
SANS_JEUNE = {"cerisier", "pommier", "noyer", "peuplier", "frene", "saule"}  # aucun jeune dans le plan, ou déjà petits
# longueur d'une feuille dessinée dans la case « masse », en part de case
FEUILLE = dict(erable=0.064, chene=0.066, chataignier=0.074, orme=0.054, hetre=0.054, frene=0.043, bouleau=0.045, saule=0.052, cerisier=0.054, pommier=0.054, noyer=0.058, peuplier=0.052)
MAX = {1: 4200, 2: 580}
OUT = os.path.join(g.ICI, "..", "..", "export", "vegetation")


def formes(e):
    return [("a", {})] + ([("b", {})] if e in DEUX else []) + ([("j", {"age": "jeune"})] if e not in SANS_JEUNE else [])


def lot(n):
    out = []
    for e in LOTS[n]:
        for i, (f, ch) in enumerate(formes(e)):
            for niv in (1, 2):
                pl = g.plante(f"{e}_{f}" + ("_moyen", "_loin")[niv - 1], e, 10 * i + len(e), niv, **ch)
                t = sum(pl.tris().values())
                h = max(p[2] for q in pl.pieces.values() for p in q.P)
                carte = g.ESPECES[e]["carte"] * (0.8 if f == "j" else 1) * g.PART[niv][1]
                taille = (5.0 if e == "saule" else carte) * FEUILLE[e]
                print(f"{pl.nom:24s} {t:5d} tris  {h:5.1f} studs  feuille {taille:.2f}  {pl.tris()}")
                assert t <= MAX[niv], (pl.nom, t)
                assert taille <= 0.50, (pl.nom, taille)
                out.append(pl)
    return out


if __name__ == "__main__":
    A = lot(sys.argv[1])
    g.ecrire_glb(os.path.join(OUT, f"arbres_lot{sys.argv[1]}.glb"), A, avec_os=False)
    if len(sys.argv) > 2:
        from PIL import Image

        import apercu2 as ap

        ims = []
        for tex, ess in (("rameaux.png", {"erable", "saule"}), ("rameaux_b.png", None)):
            S = [a for a in A if (a.nom.split("_")[0] in ("erable", "saule")) == (ess is not None)]
            for a in S:
                for r in ("Tronc", "Tronc_clair"):
                    if r in a.pieces:
                        a.pieces[r].UV = []
            for k in range(0, len(S), 6):
                L = S[k:k + 6]
                ims.append(ap.apercu.rendre([(a, ((i - (len(L) - 1) / 2) * 25, 0), 0, dict(ap.PAL, Tronc_clair=(210, 202, 190))) for i, a in enumerate(L)], W=350 * len(L), H=480, vue=36, dist=130, oeil=6, horizon=0.86,
                                            texture=os.path.join(OUT, tex), joueur=(-len(L) * 12.5 + 3, -9), ss=2))
        o = Image.new("RGB", (max(i.width for i in ims), sum(i.height for i in ims)))
        y = 0
        for i in ims:
            o.paste(i, (0, y))
            y += i.height
        o.save(sys.argv[2], quality=86)
