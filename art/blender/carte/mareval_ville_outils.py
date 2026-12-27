"""Socle du domaine mareval_ville : reprend les formes, maisons et meubles de cote_port et ajoute ce qui manque ici
(vantaux livrés à part, fondations de 3 studs sous le sol, coquille visitable, manifeste au format des règles Studio).
"""
import json
import math
import os
import time

import cote_port_outils as O
import cote_port_formes as F
import cote_port_mareval as M
import cote_port_meubles as B
from cote_port_outils import PI, TAU, lerp, rot
from mathutils import Vector

DOMAINE = "mareval_ville"
SORTIE = O.OUT = os.path.join(O.ART, "export", "carte", DOMAINE)
BROUILLON = "/tmp/claude-0/s/466780341681/scratchpad/mareval_ville"
MODELES = []

# enduits passés, granits et bois peints
OCRE, ROSE, SAUGE, BLEU = (214, 176, 118), (208, 160, 148), (164, 176, 142), (146, 170, 182)
CREME, PAILLE, BRIQUE, VERDAU = (228, 214, 180), (216, 196, 134), (184, 132, 112), (138, 170, 164)
GRIS = (206, 202, 192)
GRANIT, GRANIT_R, GRANIT_B = (188, 184, 178), (192, 174, 164), (170, 174, 180)

# 6 pièces au plus par maison
MAISON = M.MAISON                                        # Wall, Stone, Roof, Wood, Accent, Glow
MAISON_V = {**M.MAISON, "Glass": "Glow"}                  # visitable : 6 pièces
BATI = {"Glass": "Glow", "Rope": "Wood", "Sail": "Wall", "Moss": "Accent", "WoodB": "Wood"}   # Wall, Stone, Roof, Wood, Trim, Accent, Glow, Glass


def modele(nom, titre, lot, cat, fn, notes, coul=None, alias=None, max_pieces=6, lod=True, visitable=False, interieur=None, **k):
    MODELES.append(dict(nom=nom, titre=titre, lot=lot, cat=cat, fn=fn, notes=notes, coul=coul, alias=alias or MAISON, max_pieces=max_pieces,
                        lod=lod, base=False, biomes=["cote_rocheuse", "falaises_calcaires"], visitable=visitable, **k))
    if interieur:
        MODELES[-1]["interieur"] = nom + "_interieur"
        MODELES.append(dict(nom=nom + "_interieur", titre=titre + ", intérieur", lot=lot, cat="interieur", fn=interieur, lod=False, base=False,
                            notes="Même origine que " + nom + " ; à charger à moins de 120 studs.", coul=coul, max_pieces=8, visitable=True,
                            alias={"WoodB": "Wood", "Moss": "Accent"}, biomes=["cote_rocheuse", "falaises_calcaires"]))


# -- portes : le vantail est un GLB à part ---------------------------------------------------------


def porte_libre(a, x, l=6.0, h=9.0, arc=0.0, y=-14.0, z=0.5, tour="Stone", pp="WoodB", visitable=False, nom="porte", marche=True, fond=True):
    """Encadrement de F.porte sans vantail (le trou est à prévoir dans le mur). Note la porte pour le manifeste."""
    garde = F.vantail
    F.vantail = lambda *q, **k: None
    try:
        F.porte(a, x, z, l, h, arc, y=y, tour=tour, marche=False, pp=pp)
    finally:
        F.vantail = garde
    if marche:
        a.boite(tour or "Stone", (x, y - 1.0, z - 0.4), (l + 1.4, 2.0, 0.3), j=0.03)
        a.col((x, y - 1.0, (z - 0.25) / 2), (l + 1.4, 2.0, z - 0.25))
    if not visitable and fond:
        a.face("WoodB", [(x - l / 2, y + 1.0, z), (x + l / 2, y + 1.0, z), (x + l / 2, y + 1.0, z + h + arc), (x - l / 2, y + 1.0, z + h + arc)], (0, -1, 0))
    w = a.T @ Vector((x, y, z))
    g = a.T @ Vector((x - l / 2, y + 0.6, z))
    a.portes.append(dict(nom=nom, position=[round(v, 2) for v in w], largeur=l, hauteur=h, arc=arc, pivot=[round(v, 2) for v in g],
                         rot_z=round(math.degrees(a.T.to_euler().z), 1), sens=1, pp=pp))


def vantail(l, h, arc, pp):
    def fn(a):
        F.vantail(a, l - 0.12, h - 0.06, "Accent" if pp == "Accent" else "WoodB", "Trim", arc, planches=6)
    return fn


def T(x, z, l=6.0, h=9.0, arc=0.0):
    """Trou de porte pour `facade` (z relatif à l'étage) : le mur s'ouvre, rien n'est posé dedans."""
    return dict(t="trou", x=x, z=z, l=l, h=h, arc=arc)


# -- structure -------------------------------------------------------------------------------------


def fondation(a, w, y0=-14.0, y1=14.0, p="Stone"):
    """Socle plein qui s'enfonce de 3 studs."""
    a.boite(p, (0, (y0 + y1) / 2, -1.55), (w, y1 - y0, 3.0))


def bati_plein(a, w, h, y0=-14.0, y1=14.0):
    """Collision d'une maison fermée."""
    a.col((0, (y0 + y1) / 2, (h - 3) / 2), (w, y1 - y0, h + 3))


def col_coquille(a, w, h=15.0, portes=(), y0=-14.0, y1=14.0, plafond=True, sol=True):
    """Collisions d'un rez visitable : sol, murs percés des portes (x, l, haut), plafond, masse au-dessus."""
    if sol:
        a.col((0, (y0 + y1) / 2, -1.25), (w, y1 - y0, 3.5))
    for s in (-1, 1):
        a.col((s * (w / 2 - 0.45), (y0 + y1) / 2, h / 2), (0.9, y1 - y0, h))
    a.col((0, y1 - 0.45, h / 2), (w, 0.9, h))
    x = -w / 2
    for px, l, hp in sorted(portes):
        if px - l / 2 - x > 0.1:
            a.col(((x + px - l / 2) / 2, y0 + 0.45, h / 2), (px - l / 2 - x, 0.9, h))
        a.col((px, y0 + 0.45, (hp + h) / 2), (l, 0.9, h - hp))
        x = px + l / 2
    if w / 2 - x > 0.1:
        a.col(((x + w / 2) / 2, y0 + 0.45, h / 2), (w / 2 - x, 0.9, h))


def fenetres_dos(n, w, z=4.5, l=2.8, h=5.0):
    return [M.V(x, z, l, h, tour=None) for x in ([0] if n == 1 else [-w * 0.24, w * 0.24])]


def etages(a, w, niv, visite=(), dos=None):
    """M.etages sans porte soudée à l'arrière : deux fenêtres par niveau par défaut."""
    M.etages(a, w, niv, visite, {i: (dos or {}).get(i, fenetres_dos(2, w)) for i in range(len(niv))})


def toit_long(a, w, z, zf, yf=0.0, deb=1.4, ya=-14.0, rang=1.4, larg=1.6, mur_feu=True):
    """M.toit_rue avec égout débordant : on ferme la bande entre le haut du mur et le dessous du toit, devant et derrière."""
    y0, y1 = ya - deb, 14.6
    M.toit_rue(a, w, y0, y1, z, zf, yf, rang, larg, mur_feu)
    for y, q, s in ((ya, y0, -1), (14.0, y1, 1)):
        zb = lerp(z, zf, (y - q) / (yf - q))
        a.boite("Wall", (0, y - s * 0.4, (z + zb) / 2 - 0.05), (w - 0.02, 0.8, zb - z + 0.1))
    M.flancs(a, w, ya, 14.0, lerp(z, zf, (ya - y0) / (yf - y0)) - 0.2, zf - 0.2, yf)
    M.cotes(a, w, z, lerp(z, zf, (ya - y0) / (yf - y0)) - z - 0.2, ya)


def pignon(a, w, z, prof, fini="Wall", baies=(), y=-14.0, ep=0.9, tranche=None, arriere_fini="Wall"):
    """Murs de pignon (rue et arrière) suivant le profil symétrique [(x, z)] de gauche à droite."""
    g = [(x, q) for x, q in prof]
    a.mur(fini, -w / 2, w / 2, g, ep, M.trous(list(baies)), z0=z, y=y, dos=False, dessus=False, bouts=False)
    for b in baies:
        M.baie(a, b, y, "Glow")
    if tranche:
        for (x0, z0), (x1, z1) in zip(g, g[1:]):
            a.poutre(tranche, (x0, y + 0.4, z0 + 0.1), (x1, y + 0.4, z1 + 0.1), 1.4, 0.55)
    with a.at(rz=180):
        a.mur(arriere_fini, -w / 2, w / 2, g, 0.9, [], z0=z, y=-14.0, dos=False, dessus=False, bouts=False)


def demi(prof):
    """Profil gauche [(x, z)...faîte] -> profil complet."""
    return prof + [(-x, z) for x, z in reversed(prof[:-1])]


# -- collisions et ornements ------------------------------------------------------------------------


def col_toit(a, w, z, zf, y0=-14.0, y1=14.0):
    """Toit à pignon sur rue : deux rampes (boîtes inclinées) le long des pans."""
    for s in (-1, 1):
        with a.at(rz=90 * s):
            a.rampe(((y0 + y1) / 2 * s, -w / 2, z), ((y0 + y1) / 2 * s, 0, zf), y1 - y0, 0.9)


def col_toit_long(a, w, z, zf, yf=0.0, y0=-15.4, y1=14.6):
    a.rampe((0, y0, z), (0, yf, zf), w, 0.9)
    with a.at(rz=180):
        a.rampe((0, -y1, z), (0, -yf, zf), w, 0.9)


def store(a, x0, x1, z, y=-14.0, av=2.8, chute=1.6, bandes=("Accent", "Wall")):
    """Banne de toile rayée, épaisse, sur deux bras de fer."""
    n = max(3, round((x1 - x0) / 1.4))
    for i in range(n):
        u, v = lerp(x0, x1, i / n), lerp(x0, x1, (i + 1) / n)
        p = bandes[i % 2]
        a.extrude(p, [(u, y, z), (u, y - av, z - chute), (u, y - av, z - chute - 0.18), (u, y, z - 0.18)], (v - u, 0, 0))
        a.extrude(p, [(u, y - av, z - chute), (u + (v - u) / 2, y - av, z - chute - 1.0), (v, y - av, z - chute)], (0, -0.14, 0))
    for x in (x0 + 0.2, x1 - 0.2):
        a.poutre("Trim", (x, y, z - chute - 2.0), (x, y - av + 0.2, z - chute - 0.2), 0.18)


def motif_pain(a, p="Accent"):
    a.extrude(p, [(-0.95, 0, -0.3), (-0.6, 0, -0.55), (0.6, 0, -0.55), (0.95, 0, -0.3), (0.8, 0, 0.25), (0.35, 0, 0.55), (-0.35, 0, 0.55), (-0.8, 0, 0.25)], (0, -0.14, 0), (False, True))
    for u in (-0.4, 0.05, 0.5):
        a.poutre("Sail", (u - 0.2, -0.17, -0.1), (u + 0.15, -0.17, 0.3), 0.12)


def motif_tonneau(a, p="Accent"):
    a.extrude(p, [(-0.5, 0, -0.75), (0.5, 0, -0.75), (0.75, 0, -0.25), (0.75, 0, 0.25), (0.5, 0, 0.75), (-0.5, 0, 0.75), (-0.75, 0, 0.25), (-0.75, 0, -0.25)], (0, -0.14, 0), (False, True))
    for v in (-0.35, 0.35):
        a.boite("Trim", (0, -0.17, v), (1.45, 0.08, 0.14))


def motif_voile(a, p="Accent"):
    a.extrude("Sail", [(-0.1, 0, -0.4), (0.8, 0, -0.4), (-0.1, 0, 0.95)], (0, -0.12, 0), (False, True))
    a.extrude("Sail", [(-0.25, 0, -0.4), (-0.85, 0, -0.4), (-0.25, 0, 0.5)], (0, -0.12, 0), (False, True))
    a.extrude(p, [(-0.9, 0, -0.55), (0.95, 0, -0.55), (0.6, 0, -0.9), (-0.65, 0, -0.9)], (0, -0.14, 0), (False, True))


def motif_bobine(a, p="Accent"):
    a.boite(p, (0, -0.1, 0), (0.8, 0.14, 1.0))
    for v in (-0.6, 0.6):
        a.boite("Sail", (0, -0.12, v), (1.3, 0.18, 0.22))


def pot(a, x, y, z, e=1.0):
    """Pot de terre et feuilles (0,2 à 0,4 stud)."""
    a.revol("Stone", (x, y, z), [(0.45 * e, 0), (0.75 * e, 0.9 * e), (0.82 * e, 1.0 * e), (0.66 * e, 1.0 * e), (0.0, 0.85 * e)], 8)
    for i in range(14 if a.d else 4):
        q = Vector((x + a.u(-0.5, 0.5) * e, y + a.u(-0.5, 0.5) * e, z + e + a.u(0, 0.7) * e))
        a.deux("Accent", [q, q + Vector((0.3, 0.1, 0.1)), q + Vector((0.2, -0.1, 0.4)), q + Vector((-0.1, 0, 0.3))])


def foyer_clos(origine):
    """Ferme le dos, le dessus et le dessous de la hotte de B.cheminee_int."""
    def fn(a, x, y, z, h, rz=0.0, l=6.0, prof=2.2, pierre="Stone", **k):
        origine(a, x, y, z, h, rz, l, prof, pierre, **k)
        with a.at(x, y, z, rz=rz):
            a.boite(pierre, (0, 0.02, h / 2), (l, 0.1, h))
            a.face(pierre, [(-l / 2, -prof, 5.7), (l / 2, -prof, 5.7), (l / 2, 0, 5.7), (-l / 2, 0, 5.7)], (0, 0, -1))
            a.face(pierre, [(-l * .3, -prof * .6, h), (l * .3, -prof * .6, h), (l * .3, 0, h), (-l * .3, 0, h)], (0, 0, 1))
    return fn


# -- production ------------------------------------------------------------------------------------


class Atelier(O.A):
    def __init__(self, *q, **k):
        super().__init__(*q, **k)
        self.portes = []
        self.clos = False

    def solide(self, p, pts, faces, sans=()):
        """Dans les intérieurs, aucune face omise : la pièce reste fermée même vue de derrière."""
        super().solide(p, pts, faces, () if self.clos else sans)


def produire(md):
    """O.produire (GLB, LOD), puis la fiche est mise au format Studio ; les vantaux sont exportés à part."""
    garde = O.A
    vus = []

    def fab(*q, **k):
        a = Atelier(*q, **k)
        a.clos = md["cat"] == "interieur"
        vus.append(a)
        return a
    O.A = fab
    plafond, foyer = B.plafond, B.cheminee_int
    B.cheminee_int = foyer_clos(foyer)
    B.plafond = lambda a, x0, x1, y0, y1, z, p="Wood": a.boite(p, ((x0 + x1) / 2, (y0 + y1) / 2, z + 0.05), (x1 - x0, y1 - y0, 0.1))
    try:
        e = O.produire(md)
    finally:
        O.A, B.plafond, B.cheminee_int = garde, plafond, foyer
    a = vus[0]
    e["collisions"] = [dict(centre=c["centre"], taille=c["taille"], rot_z=c["rz"], pente=c["pente"]) for c in a.cols]
    for d, q in zip(("fichier", "lod_fichier", "lod2_fichier"), (0, 1, 2)):
        if d in e and q:
            e.setdefault("lod", []).append(dict(fichier=e[d], triangles=e[f"triangles_lod{q}"]["total"]))
    e["visitable"] = md.get("visitable", False)
    e.pop("porte", None)
    if md.get("interieur"):
        e["interieur"] = md["interieur"]
    res = [e]
    portes = []
    for i, p in enumerate(a.portes):
        nv = md["nom"] + ("_porte" if not i else f"_porte{i + 1}")
        fv = O.produire(dict(nom=nv, titre="Vantail de " + md["titre"], lot=md["lot"], cat="vantail", fn=vantail(p["largeur"], p["hauteur"], p["arc"], p["pp"]),
                             lod=False, base=False, coul=md.get("coul"), alias={}, max_pieces=3, biomes=md["biomes"],
                             notes="Origine sur l'axe des gonds, au sol du seuil ; ouvrir vers l'intérieur : sens x 95 degrés."))
        res.append(fv)
        portes.append({k: p[k] for k in ("nom", "position", "largeur", "hauteur", "pivot", "rot_z", "sens")} | {"vantail": fv["fichier"]})
    if portes:
        e["portes"], e["porte"] = portes, portes[0]["position"]
    return res


def manifeste(entrees, ordre):
    ch = os.path.join(SORTIE, "manifeste.json")
    anc = {e["nom"]: e for e in json.load(open(ch, encoding="utf-8"))["modeles"]} if os.path.exists(ch) else {}
    for e in entrees:
        anc[e["nom"]] = e
    rang = {n: i for i, n in enumerate(ordre)}
    d = dict(version=1, domaine=DOMAINE, unite="1 unité = 1 stud, Z haut (GLB : Y haut, donc x, z, -y), façade vers -Y, sol à z = 0, fondations jusqu'à -3",
             origine="centre de la parcelle au sol ; l'emprise donne les débords", angles="degres",
             collisions="boîtes invisibles : centre, taille, rot_z (autour de Z), pente (autour de l'axe X local, monte vers +Y local)",
             portes="Poser `vantail` au `pivot`, tourné de rot_z ; ouverture vers l'intérieur : ajouter sens x 95 degrés.",
             textures="MaterialVariant de art/blender/batiments/textures.py, projetées sans UV",
             modeles=sorted(anc.values(), key=lambda e: (e["lot"], rang.get(e["nom"].split("_porte")[0], 99), e["nom"])))
    json.dump(d, open(ch, "w", encoding="utf-8"), indent=1, ensure_ascii=False)
