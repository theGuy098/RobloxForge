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
    "brasillon_maison_forgeron": [((-3, -10.6, 7), (6, 9, 5), 18), ((14, -11, 22), (-10, 6, 18), 20)],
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
                lampe(V(p["pos"]) + V((0, 0, 1)), 9000 if p["genre"] == "feu" else 5200, (1, .55, .25) if p["genre"] == "feu" else (1, .75, .45), 1)
        a, b = V(o), V(c)
        q = a.lerp(b, .55)
        figure(q.x, q.y - 1, round(a.z - 6, 1) + .6)
        rendre(os.path.join(dossier, f"{nom}_dedans{i + 1}.png"), o, c, f, (1120, 700), 20, "dedans", halo=.4)


def fiches(noms, dossier):
    """Une fiche par modèle : dehors de trois quarts, à hauteur de joueur, et l'intérieur s'il existe."""
    inf = infos()
    for nom in noms:
        e = inf[nom]
        tx, ty, tz = e["taille"]
        R = max(tx, ty * 0.9, tz * 1.45)
        c = V(((e["emprise"]["min"][0] + e["emprise"]["max"][0]) / 2, (e["emprise"]["min"][1] + e["emprise"]["max"][1]) / 2, (e["emprise"]["min"][2] + e["emprise"]["max"][2]) / 2))
        ciel = "jour" if K.MODELES[nom]["style"] == "cruxmont" else "braise"
        reset()
        relire(nom)
        sol((92, 98, 96) if ciel == "jour" else (78, 70, 70))
        figure(e["emprise"]["max"][0] * 0.4, e["emprise"]["min"][1] - 4)
        feux(nom, inf=inf)
        rendre(os.path.join(dossier, f"{nom}.png"), c + V((-0.62, -1.2, 0.26)) * R * 1.0, c - V((0, 0, tz * 0.02)), 40, (1120, 760), 14, ciel)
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


def terrasse(x0, x1, y0, y1, z, rgb):
    """Plateau de décor pour les planches (pas livré)."""
    me = bpy.data.meshes.new("terrasse")
    n = 40
    P = [(x0 + (x1 - x0) * i / n, y0 + 2.5 * noise.noise(V((i * .9, 1, 2))), z) for i in range(n + 1)]
    P += [(p[0], p[1] - 3, -1) for p in P] + [(x0, y1, z), (x1, y1, z)]
    F = [(n + 1 + i, n + 2 + i, i + 1, i) for i in range(n)] + [tuple(range(n + 1)) + (2 * n + 3, 2 * n + 2)]
    me.from_pydata(P, [], F)
    mt = bpy.data.materials.new("terrasse")
    mt.use_nodes = True
    mt.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = tuple((c / 255) ** 2.2 for c in rgb) + (1,)
    mt.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = .95
    me.materials.append(mt)
    bpy.context.scene.collection.objects.link(bpy.data.objects.new("terrasse", me))


def poser(liste, inf, e=2500):
    for nom, x, y, z, rz in liste:
        relire(nom, x, y, z, rz)
        feux(nom, x, y, z, rz, e, inf)


BRASILLON = [
    ("brasillon_forge_kolven", 0, 168, 10, 0), ("canal_tete", 0, 84, 10, 0), ("canal_chute", 0, 60, 0, 0), ("canal_croix", 0, 36, 0, 0),
    ("canal_droit", 0, 12, 0, 0), ("canal_droit", 0, -12, 0, 0), ("canal_droit", 0, -36, 0, 0), ("canal_droit", 0, -60, 0, 0),
    ("canal_droit", 24, 36, 0, 90), ("canal_virage", 48, 36, 0, -90), ("brasillon_maison_canal", 48, 4, 0, 0), ("canal_droit", 48, -28, 0, 0), ("canal_droit", 48, -52, 0, 0),
    ("canal_droit", -24, 36, 0, 90), ("canal_virage", -48, 36, 0, 0), ("canal_droit", -48, 12, 0, 0), ("canal_droit", -48, -12, 0, 0), ("canal_droit", -48, -36, 0, 0), ("canal_droit", -48, -60, 0, 0),
    ("pont_basalte", 0, -30, 0, 0), ("pont_grille", -48, -34, 0, 0), ("pont_basalte", 48, -46, 0, 0),
    ("brasillon_maison_haute", -24, 6, 0, 0), ("brasillon_maison_forgeron", -84, 34, 0, 50), ("brasillon_maison_tablee", -92, -34, 0, 70),
    ("brasillon_maison_jumelle", 104, 30, 0, -40), ("brasillon_maison_orgue", 100, -38, 0, -60), ("brasillon_bains", 112, 124, 10, -20), ("brasillon_halle_enclumes", -118, 118, 10, 14),
]


@vue_
def brasillon_ville(f):
    inf = infos()
    poser(BRASILLON, inf)
    sol((84, 74, 72), relief=0)
    terrasse(-420, 420, 74, 700, 10, (78, 70, 70))
    for i in range(-3, 4):
        relire("muraille_cendre_" + "abc"[i % 3], 160 * i, 430, 0, lod=1)
    for x, y in ((-12, -48), (14, -30), (-30, -26), (20, 60), (-66, -8), (72, -30)):
        figure(x, y)
    rendre(f, (-96, -262, 96), (4, 52, 20), 30, ciel="soir")


@vue_
def brasillon_rue(f):
    """À hauteur de joueur, entre les canaux, vers la forge de Kolven."""
    inf = infos()
    poser(BRASILLON, inf)
    sol((84, 74, 72), relief=0)
    terrasse(-420, 420, 74, 700, 10, (78, 70, 70))
    for x, y in ((16, -22), (24, 40), (-12, -20)):
        figure(x, y)
    rendre(f, (22, -96, 9), (-8, 60, 30), 24, ciel="soir")
