"""Vues du chantier : fiches par modèle et planches d'ensemble. Tout est relu depuis les GLB exportés."""
import json

from braise_cruxmont_kit import *  # noqa: F401,F403
import braise_cruxmont_kit as K

VUES = {}


def vue_(fn):
    VUES[fn.__name__] = fn
    return fn


def infos():
    with open(os.path.join(K.OUT, "manifeste.json"), encoding="utf-8") as f:
        return {e["nom"]: e for e in json.load(f)["modeles"]}


def vue(nom, dossier):
    reset()
    fichier = os.path.join(dossier, f"braise_cruxmont_{nom}.png")
    VUES[nom](fichier)


def feux(nom, x=0, y=0, z=0, rz=0, e=900, inf=None):
    inf = inf or infos()
    M = Matrix.Translation((x, y, z)) @ Matrix.Rotation(rad(rz), 4, "Z")
    for p in inf[nom].get("points", []):
        if p["genre"] in ("feu", "lampe", "braise"):
            f = {"feu": 1.0, "lampe": 0.35, "braise": 60}[p["genre"]]
            lampe(M @ V(p["pos"]) + V((0, 0, 1.5)), e * f, (1, 0.48, 0.18) if p["genre"] != "lampe" else (1, 0.72, 0.4))


# vues d'intérieur : nom -> [(œil, cible, focale)]
DEDANS = {
    "brasillon_maison_forgeron": [((-13, -10, 6), (8, 8, 5), 20), ((14, -11, 22), (-10, 6, 18), 20)],
    "brasillon_maison_tablee": [((17, -3.6, 6.4), (-10, 9, 6), 19)],
    "brasillon_forge_kolven": [((-26, -28, 8), (8, 10, 9), 20), ((38, -26, 9), (-10, 14, 9), 20)],
    "brasillon_bains": [((-28, -21, 8), (8, 8, 5), 20)],
}


def dedans(nom, dossier, inf=None):
    inf = inf or infos()
    for i, (o, c, f) in enumerate(DEDANS.get(nom, ())):
        reset()
        relire(nom)
        relire(nom, interieur=True)
        sol()
        for p in inf[nom]["points"]:
            if p["genre"] in ("feu", "lampe"):
                lampe(V(p["pos"]) + V((0, 0, 1)), 2600 if p["genre"] == "feu" else 1100, (1, .55, .25) if p["genre"] == "feu" else (1, .75, .45), 1)
        a, b = V(o), V(c)
        q = a.lerp(b, .55)
        figure(q.x, q.y - 1, b.z - 5 if False else round(a.z - 6, 1) + .6)
        rendre(os.path.join(dossier, f"{nom}_dedans{i + 1}.png"), o, c, f, (1120, 700), 20, "dedans", halo=.4)


def fiches(noms, dossier):
    """Une fiche par modèle : dehors de trois quarts, à hauteur de joueur, et l'intérieur s'il existe."""
    inf = infos()
    for nom in noms:
        e = inf[nom]
        tx, ty, tz = e["taille"]
        R = max(tx, ty * 0.9, tz * 1.25)
        c = V(((e["emprise"]["min"][0] + e["emprise"]["max"][0]) / 2, (e["emprise"]["min"][1] + e["emprise"]["max"][1]) / 2, (e["emprise"]["min"][2] + e["emprise"]["max"][2]) / 2))
        ciel = "jour" if K.MODELES[nom]["style"] == "cruxmont" else "braise"
        reset()
        relire(nom)
        sol((92, 98, 96) if ciel == "jour" else (78, 70, 70))
        figure(e["emprise"]["max"][0] * 0.4, e["emprise"]["min"][1] - 4)
        feux(nom, inf=inf)
        rendre(os.path.join(dossier, f"{nom}.png"), c + V((-0.62, -1.25, 0.42)) * R * 1.12, c - V((0, 0, tz * 0.02)), 38, (1120, 760), 14, ciel)
        dedans(nom, dossier, inf)


@vue_
def porte_ouverte(f):
    """Prologue de la planche : la porte ouverte, de près."""
    relire("porte_braise_ouverte")
    for i, x in enumerate((-200, 200)):
        relire(("muraille_cendre_c", "muraille_cendre_b")[i], x)
    sol((84, 78, 72), relief=5)
    feux("porte_braise_ouverte", e=30000)
    figure(-6, -66)
    figure(8, -62)
    rendre(f, (-88, -390, 24), (4, 0, 118), 26, ciel="soir")


@vue_
def porte_fermee(f):
    relire("porte_braise_fermee")
    for i, x in enumerate((-360, -200, 200, 360)):
        relire(("muraille_cendre_a", "muraille_cendre_c", "muraille_cendre_b", "muraille_cendre_a")[i], x)
    sol((104, 112, 82), relief=8)
    feux("porte_braise_fermee", e=12000)
    figure(-6, -90)
    rendre(f, (150, -520, 60), (0, 0, 112), 30, ciel="jour")


@vue_
def porte_loin(f):
    """Silhouette à 1 100 studs, avec les LOD2 : ce que voit un joueur de loin."""
    relire("porte_braise_fermee", lod=2)
    for i in range(-5, 6):
        if abs(i) > 0:
            relire("muraille_cendre_" + "abc"[i % 3], 160 * i + (40 if i > 0 else -40), 6 * (i % 2), lod=2)
    sol((104, 120, 78), relief=20)
    rendre(f, (-260, -1060, 40), (0, 0, 90), 38, ciel="soir")
