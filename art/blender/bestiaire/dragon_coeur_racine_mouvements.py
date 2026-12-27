"""Mouvements et effets de Yggdrakhan (dragon_coeur_racine). Repère du jeu : X droite, Y haut, avant -Z ; degrés et studs.

La mort demande une vraie cinématique : la graine quitte la cage, roule au sol, se redresse, s'ouvre, et un petit arbre en sort. Ses clés
sont calculées ici, image par image, à partir des pivots de rig.json (si la forme du dragon change : relancer --texture, puis --anim)."""
import json
import math
import os

from mathutils import Matrix, Vector as V

ID = "dragon_coeur_racine"
_RIG = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "export", "bestiaire", ID, "rig.json"))
PIEDS = ("PatteAvG", "PatteAvD", "PatteArG", "PatteArD")
PLANTES = {"@" + p: (0, 0, 0) for p in PIEDS}
IPS = 30


# ---------------------------------------------------------------------------------------------------------------- petits outils
def miroir(d):
    """Complète une pose écrite à gauche : le côté droit est le symétrique (ry, rz et tx changent de signe)."""
    r = dict(d)
    for n, v in d.items():
        if n.endswith("G") and n[:-1] + "D" not in d:
            v = tuple(v) + (0,) * (6 - len(v))
            r[n[:-1] + "D"] = (v[0], -v[1], -v[2], -v[3], v[4], v[5])
    return r


def lucioles(T, tours=1):
    """Les deux orbites tournent en sens contraire. tours = 0 : cycle court (marche), elles flottent sur place."""
    if not tours:
        z = {"LuciolesA": (0, 0, 0), "LuciolesB": (0, 0, 0)}
        return [(0, z, "doux"), (T / 2, {"LuciolesA": (0, 9, 0, 0, 0.4, 0), "LuciolesB": (0, -9, 0, 0, -0.35, 0)}, "doux"), (T, z, "doux")]
    e, n = 1e-4, max(4, 4 * tours)
    r = [(T * k / n - (e if k == n else 0), {"LuciolesA": (3 * math.sin(k * 1.57), 360 * tours * k / n, 0, 0, 0.35 * math.sin(k * 1.57), 0),
                                            "LuciolesB": (-3 * math.sin(k * 1.57), -360 * tours * k / n, 0, 0, -0.35 * math.sin(k * 1.57), 0)}, "lineaire") for k in range(n + 1)]
    return r + [(T, {"LuciolesA": (0, 0, 0), "LuciolesB": (0, 0, 0)}, "lineaire")]


def battements(debut, fin, n, force=1.0):
    """Le cœur : double battement, les deux lobes s'écartent autour de leur base et la graine pousse vers l'avant."""
    p, r = (fin - debut) / n, []

    def pose(f):
        f *= force
        return {"GraineG": (0, 5 * f, 9 * f, -0.07 * f, 0, 0), "GraineD": (0, -5 * f, -9 * f, 0.07 * f, 0, 0), "Graine": (0, 0, 0, 0, 0.03 * f, -0.08 * f)}
    for i in range(n):
        t = debut + i * p
        r += [(t, pose(0), "vif"), (t + 0.13 * p, pose(1), "doux"), (t + 0.30 * p, pose(0.25), "vif"), (t + 0.42 * p, pose(0.7), "sortie"), (t + 0.8 * p, pose(0), "doux")]
    return r + [(fin, pose(0), "doux")]


def tremble(debut, fin, base, amp, n):
    """Tremblement autour d'une pose : amp = {articulation: (écarts)} alterne de signe et s'éteint."""
    r = []
    for i in range(n + 1):
        s = (1 if i % 2 else -1) * (1 - 0.6 * i / n)
        q = dict(base)
        for j, a in amp.items():
            b = tuple(base.get(j, (0,) * 6)) + (0,) * 6
            q[j] = tuple(b[k] + (a[k] if k < len(a) else 0) * s for k in range(6))
        r.append((debut + (fin - debut) * i / n, q, "doux"))
    return r


# ---------------------------------------------------------------------------------------------------------------- poses qui se répètent
AILES_PLIEES = miroir({"AileG": (6, 62, 30), "BoutAileG": (0, 34, 34), "RameauMiG": (0, 22, 30), "RameauBasG": (0, 8, 22)})
AILES_HAUTES = miroir({"AileG": (8, 12, -34), "BoutAileG": (0, 6, -20), "RameauMiG": (0, 4, -12), "RameauBasG": (0, 0, -4)})
AILES_BASSES = miroir({"AileG": (-6, -20, 20), "BoutAileG": (0, -14, 14), "RameauMiG": (0, -10, 10), "RameauBasG": (0, -6, 8)})
SOUPLES = {"Barbe": ("Tete+Cou3+Cou2+Machoire", 0.16, 0.8), "Queue3": ("Queue2+Queue1", 0.18, 0.9), "Queue4": ("Queue2+Queue1", 0.32, 1.1),
           "RameauMiG": ("BoutAileG+AileG", 0.07, 0.55), "RameauMiD": ("BoutAileD+AileD", 0.07, 0.55),
           "RameauBasG": ("BoutAileG+AileG", 0.13, 0.7), "RameauBasD": ("BoutAileD+AileD", 0.13, 0.7)}


def queue_leve(a):
    """Dans les poses, Queue rx > 0 lève la queue ; elle part vers l'arrière, donc le jeu veut le signe inverse."""
    a["cles"] = [(t, {j: (-v[0], *v[1:]) if j.startswith("Queue") else v for j, v in d.items()}, e) for t, d, e in a["cles"]]
    return a


def pose(*d, **k):
    r = {}
    for x in d:
        r.update(x)
    r.update(k)
    return r


# ---------------------------------------------------------------------------------------------------------------- repos, marche, course
def repos():
    """Deux respirations de vieil arbre ; à la seconde, il tourne la tête comme s'il écoutait la forêt."""
    T = 8.0

    def inspire(k, r):
        return pose(miroir({"AileG": (1, 3, -6), "BoutAileG": (0, 2, -5)}), PLANTES, Bassin=(0.6, 0, 0, 0.05 * k, 0.05, 0), Colonne=(0.8, 0, 0), Poitrine=(1.9, 0, 0), Cou=(2.5, 5 * k + r, 0), Cou2=(1.5, 4 * k + r, 0),
                    Cou3=(-1, 3 * k + r, 0), Tete=(-3, 4 * k + r, 3 * k), Machoire=(6, 0, 0), Queue1=(1, 6 * k, 0), Queue2=(1, 10 * k, 0), Queue3=(0, 9 * k, 0), Queue4=(2, 10 * k, 0))

    def expire(k, r):
        return pose(miroir({"AileG": (-1, -2, 5), "BoutAileG": (0, -2, 4)}), PLANTES, Bassin=(-0.4, 0, 0, -0.05 * k, -0.16, 0), Colonne=(-0.8, 0, 0), Poitrine=(-1.5, 0, 0), Cou=(-4, 3 * k + r, 0), Cou2=(-2, 3 * k + r, 0),
                    Cou3=(1, 2 * k + r, 0), Tete=(4, 3 * k + r, -2 * k), Machoire=(-4, 0, 0), Queue1=(-1, -6 * k, 0), Queue2=(-1, -10 * k, 0), Queue3=(0, -9 * k, 0), Queue4=(-2, -10 * k, 0))
    return {"duree": T, "boucle": True, "cles": lucioles(T) + battements(0, T, 5) + [(0, expire(1, 0), "doux"), (2.0, inspire(1, 2), "doux"), (4.0, expire(-1, 0), "doux"), (6.0, inspire(-1, -4), "doux"), (T, expire(1, 0), "doux")],
            "suite": SOUPLES}


def marche():
    """Pas d'éléphant : trois pattes au sol, le bassin chaloupe, la tête garde le cap et la queue contrebalance."""
    T = 1.7

    def appui(s):
        return pose({"AileG": (0, 14, 9 + 3 * s), "AileD": (0, -14, -9 + 3 * s), "BoutAileG": (0, 8, 8), "BoutAileD": (0, -8, -8)}, Bassin=(0, 4 * s, 3 * s, 0.10 * s, -0.42, 0), Colonne=(0, -3 * s, -1.5 * s), Poitrine=(0, -4 * s, -3 * s),
                    Cou=(-4, 2 * s, 1 * s), Cou2=(-4, 2 * s, 0), Cou3=(2, 1 * s, 0), Tete=(4, 1 * s, -1.5 * s), Machoire=(4, 0, 0), Queue1=(2, -7 * s, 0), Queue2=(0, -9 * s, 0), Queue3=(0, -9 * s, 0), Queue4=(0, -10 * s, 0))

    def passe(s):
        return pose({"AileG": (2, 14, 2), "AileD": (2, -14, -2), "BoutAileG": (0, 8, 3), "BoutAileD": (0, -8, -3)}, Bassin=(0.8, 0, 0, 0, -0.22, 0), Colonne=(0.5, 0, 0), Poitrine=(1.2, 0, 0),
                    Cou=(1, 0, 0), Cou2=(1, 0, 0), Cou3=(-1, 0, 0), Tete=(-1, 0, 0), Machoire=(8, 0, 0), Queue1=(-1, 0, 0), Queue2=(-1, 0, 0), Queue3=(0, 0, 0), Queue4=(0, 0, 0))
    return {"duree": T, "boucle": True, "pas": {"pieds": {"PatteArG": 0.0, "PatteAvG": 0.25, "PatteArD": 0.5, "PatteAvD": 0.75}, "foulee": 3.0, "appui": 0.68, "leve": 0.75, "cheville": 20},
            "cles": lucioles(T, 0) + battements(0, T, 1) + [(0, appui(1), "doux"), (T / 4, passe(1), "doux"), (T / 2, appui(-1), "doux"), (3 * T / 4, passe(-1), "doux"), (T, appui(1), "doux")],
            "suite": SOUPLES}


def course():
    """Phase 2, vitesse accrue : trot lourd, diagonales, ailes rabattues, tête en avant."""
    T = 0.86

    def temps(s):
        return pose({"AileG": (0, 34, 16), "AileD": (0, -34, -16), "BoutAileG": (0, 18, 16), "BoutAileD": (0, -18, -16)}, Bassin=(-3, 4 * s, 3 * s, 0, -0.75, 0), Colonne=(-2, -3 * s, 0), Poitrine=(-2, -4 * s, -3 * s),
                    Cou=(-15, 2 * s, 0), Cou2=(-10, 1 * s, 0), Cou3=(4, 0, 0), Tete=(16, 1 * s, 0), Machoire=(-8, 0, 0), Queue1=(9, -8 * s, 0), Queue2=(6, -10 * s, 0), Queue3=(3, -10 * s, 0), Queue4=(0, -12 * s, 0))

    def envol(s):
        return pose({"AileG": (4, 34, 4), "AileD": (4, -34, -4), "BoutAileG": (0, 18, 6), "BoutAileD": (0, -18, -6)}, Bassin=(1, 0, 0, 0, -0.38, 0), Colonne=(1, 0, 0), Poitrine=(2, 0, 0),
                    Cou=(-10, 0, 0), Cou2=(-7, 0, 0), Cou3=(1, 0, 0), Tete=(9, 0, 0), Machoire=(-2, 0, 0), Queue1=(4, 0, 0), Queue2=(3, 0, 0), Queue3=(2, 0, 0), Queue4=(0, 0, 0))
    return {"duree": T, "boucle": True, "pas": {"pieds": {"PatteArG": 0.0, "PatteAvD": 0.06, "PatteArD": 0.5, "PatteAvG": 0.56}, "foulee": 3.6, "appui": 0.55, "leve": 1.05, "cheville": 28},
            "cles": lucioles(T, 0) + battements(0, T, 1, 1.3) + [(0, temps(1), "doux"), (T / 4, envol(1), "doux"), (T / 2, temps(-1), "doux"), (3 * T / 4, envol(-1), "doux"), (T, temps(1), "doux")],
            "suite": SOUPLES}


# ---------------------------------------------------------------------------------------------------------------- attaques
def attaque():
    """Souffle de spores vertes : le dragon se tasse, gonfle le poitrail, puis balaie devant lui de droite à gauche."""
    recul = pose(PLANTES, AILES_HAUTES, Bassin=(5, 0, 0, 0, -0.45, 0.85), Colonne=(4, 0, 0), Poitrine=(8, 0, 0), Cou=(17, -4, 0), Cou2=(14, -4, 0), Cou3=(-6, 0, 0), Tete=(-20, 0, 0), Machoire=(21, 0, 0),
                 Queue1=(8, 6, 0), Queue2=(8, 8, 0), GraineG=(0, 9, 17, -0.14, 0, 0), GraineD=(0, -9, -17, 0.14, 0, 0), Graine=(0, 0, 0, 0, 0.05, -0.1))
    plein = pose(recul, Bassin=(6.5, 0, 0, 0, -0.6, 1.0), Poitrine=(10, 0, 0), Cou=(21, -7, 0), Cou2=(17, -5, 0), Tete=(-24, -3, 0), GraineG=(0, 12, 23, -0.18, 0, 0), GraineD=(0, -12, -23, 0.18, 0, 0))

    def souffle(s, j=0.0):
        return pose(PLANTES, AILES_BASSES, Bassin=(-5, 2 * s, 0, 0, -0.55, -0.75), Colonne=(-3, 2 * s, 0), Poitrine=(-5, 4 * s, 0), Cou=(-20, 9 * s, 2 * s), Cou2=(-15, 9 * s, 0), Cou3=(-3, 7 * s, 0),
                    Tete=(13 + j, 7 * s, -3 * s), Machoire=(-20 - j, 0, 0), Queue1=(-4, -9 * s, 0), Queue2=(-2, -12 * s, 0), GraineG=(0, 2, 4), GraineD=(0, -2, -4), Graine=(0, 0, 0))
    T = 3.0
    return {"duree": T, "boucle": False, "reperes": {"prepare": 0.0, "impact": 1.1, "fin": T},
            "cles": lucioles(T) + [(0, pose(PLANTES), "doux"), (0.6, recul, "doux"), (0.94, plein, "lourd"), (1.1, souffle(-1), "doux"), (1.35, souffle(-0.75, 3), "doux"), (1.6, souffle(0, -2), "doux"),
                                   (1.85, souffle(0.75, 3), "doux"), (2.1, souffle(1), "doux"), (T, dict(PLANTES), "doux"), (T, {}, "doux")],
            "suite": SOUPLES}


def speciale():
    """Racines en cercle : il se cabre, puis plante ses deux pattes avant ; les racines jaillissent autour de lui."""
    ar = {"@PatteArG": (0, 0, 0), "@PatteArD": (0, 0, 0)}
    ramasse = pose(PLANTES, AILES_PLIEES, Bassin=(-4, 0, 0, 0, -0.8, 0.35), Colonne=(-2, 0, 0), Poitrine=(-4, 0, 0), Cou=(-10, 0, 0), Cou2=(-8, 0, 0), Cou3=(4, 0, 0), Tete=(8, 0, 0), Machoire=(16, 0, 0), Queue1=(8, 0, 0), Queue2=(5, 0, 0))
    cabre = pose(ar, AILES_HAUTES, {"@PatteAvG": (0.3, 3.7, -1.5, 34), "@PatteAvD": (-0.3, 3.2, -1.2, 30)}, Bassin=(24, 0, 0, 0, -0.35, 1.1), Colonne=(9, 0, 0), Poitrine=(9, 0, 0), Cou=(6, 0, 0), Cou2=(4, 0, 0), Cou3=(-10, 0, 0),
                 Tete=(-24, 0, 0), Machoire=(-10, 0, 0), Queue1=(24, 0, 0), Queue2=(18, 0, 0), Queue3=(8, 0, 0), GraineG=(0, 7, 14, -0.1, 0, 0), GraineD=(0, -7, -14, 0.1, 0, 0))
    haut = pose(cabre, {"@PatteAvG": (0.3, 4.2, -1.6, 38), "@PatteAvD": (-0.3, 3.9, -1.4, 36)}, Bassin=(27, 0, 0, 0, -0.35, 1.15), Tete=(-28, 0, 0))
    frappe = pose(PLANTES, AILES_BASSES, Bassin=(-7, 0, 0, 0, -1.25, -0.35), Colonne=(-4, 0, 0), Poitrine=(-7, 0, 0), Cou=(-16, 0, 0), Cou2=(-12, 0, 0), Cou3=(2, 0, 0), Tete=(16, 0, 0), Machoire=(-16, 0, 0), Queue1=(18, 0, 0), Queue2=(12, 0, 0),
                  GraineG=(0, 2, 3), GraineD=(0, -2, -3))
    tient = pose(frappe, Bassin=(-5, 0, 0, 0, -0.95, -0.25), Tete=(12, 0, 0), Machoire=(-10, 0, 0), Queue1=(8, 0, 0), Queue2=(5, 0, 0))
    T = 3.0
    return {"duree": T, "boucle": False, "reperes": {"prepare": 0.0, "impact": 1.35, "fin": T},
            "cles": lucioles(T) + [(0, pose(PLANTES), "doux"), (0.35, ramasse, "doux"), (0.95, cabre, "doux"), (1.17, haut, "lourd"), (1.35, frappe, "sortie")]
            + tremble(1.5, 2.2, tient, {"Poitrine": (1.2, 0, 1.2), "Tete": (0, 2, 2), "AileG": (0, 0, 3), "AileD": (0, 0, 3)}, 7) + [(T, dict(PLANTES), "doux"), (T, {}, "doux")],
            "suite": SOUPLES}


def ultime():
    """Floraison cataclysmique : le dragon se referme comme un bourgeon, puis éclôt ; les graines retombent du ciel."""
    bourgeon = pose(PLANTES, AILES_PLIEES, Bassin=(-3, 0, 0, 0, -1.7, 0.3), Colonne=(-5, 0, 0), Poitrine=(-8, 0, 0), Cou=(-28, 0, 0), Cou2=(-26, 0, 0), Cou3=(-14, 0, 0), Tete=(-6, 0, 0), Machoire=(20, 0, 0),
                    Queue1=(10, 14, 0), Queue2=(4, 26, 0), Queue3=(0, 26, 0), GraineG=(0, 0, 0), GraineD=(0, 0, 0), Graine=(0, 0, 0))
    serre = pose(bourgeon, Bassin=(-4, 0, 0, 0, -2.0, 0.3), Cou=(-31, 0, 0))
    eclot = pose(PLANTES, miroir({"AileG": (12, 6, -46), "BoutAileG": (0, 0, -30), "RameauMiG": (0, 0, -14), "RameauBasG": (0, 0, 6)}), Bassin=(4, 0, 0, 0, -0.1, 0.1), Colonne=(3, 0, 0), Poitrine=(6, 0, 0), Cou=(24, 0, 0), Cou2=(12, 0, 0),
                 Cou3=(8, 0, 0), Tete=(14, 0, 0), Machoire=(-24, 0, 0), Queue1=(8, 0, 0), Queue2=(6, 0, 0), Queue3=(4, 0, 0), GraineG=(0, 16, 30, -0.3, 0, 0), GraineD=(0, -16, -30, 0.3, 0, 0), Graine=(0, 0, 0, 0, 0.08, -0.15))
    guette = pose(PLANTES, AILES_HAUTES, Bassin=(0, 0, 0, 0, -0.4, 0), Poitrine=(3, 0, 0), Cou=(-6, 0, 0), Cou2=(-5, 0, 0), Tete=(4, 0, 0), Machoire=(-8, 0, 0), GraineG=(0, 6, 12, -0.1, 0, 0), GraineD=(0, -6, -12, 0.1, 0, 0), Graine=(0, 0, 0))
    T = 4.6
    return {"duree": T, "boucle": False, "reperes": {"prepare": 0.0, "impact": 1.5, "pluie": 2.1, "fin": T},
            "cles": lucioles(T, 2) + [(0, pose(PLANTES), "doux"), (0.7, bourgeon, "doux")] + tremble(0.85, 1.3, serre, {"Poitrine": (0.8, 0, 1.5), "AileG": (0, 0, 3), "AileD": (0, 0, 3), "Tete": (0, 0, 2)}, 6)
            + [(1.5, eclot, "doux")] + tremble(1.65, 2.9, eclot, {"Tete": (2, 3, 2), "Machoire": (3, 0, 0), "AileG": (0, 2, 4), "AileD": (0, 2, -4), "Poitrine": (0.8, 0, 0.6)}, 11)
            + [(3.7, guette, "doux"), (T, dict(PLANTES), "doux"), (T, {}, "doux")], "suite": SOUPLES}


# ---------------------------------------------------------------------------------------------------------------- scènes de boss
def apparition():
    """Il se déracine : une souche tapie, qui arrache ses pattes une à une, puis se dresse et rugit."""
    souche = pose(PLANTES, miroir({"AileG": (6, 58, 20), "BoutAileG": (0, 34, 26), "RameauMiG": (0, 22, 14), "RameauBasG": (0, 8, 6)}), Bassin=(-2, 0, 0, 0, -2.45, 0.2), Colonne=(-3, 0, 0), Poitrine=(-4, 0, 0), Cou=(-34, 0, 0), Cou2=(-34, 0, 0), Cou3=(-16, 0, 0), Tete=(6, 0, 0), Machoire=(22, 0, 0), Queue1=(14, 10, 0), Queue2=(6, 24, 0), Queue3=(0, 24, 0))
    eveil = pose(souche, Cou=(-26, 0, 0), Cou2=(-28, 0, 0), Tete=(4, 8, 6), Machoire=(16, 0, 0))
    pg = pose(souche, {"@PatteAvG": (-0.35, 2.0, -0.7, 26)}, Bassin=(3, 0, -7, 0.35, -1.9, 0.35), Poitrine=(3, 0, -7), Cou=(-22, 12, 0), Cou2=(-22, 8, 0), Tete=(4, 6, 8), Machoire=(6, 0, 0))
    ag = pose(pg, {"@PatteAvG": (0, 0, 0)}, Bassin=(-2, 0, 3, 0, -1.85, 0), Poitrine=(-3, 0, 3), Tete=(8, 0, -4))
    pd = pose(souche, {"@PatteAvD": (0.35, 2.2, -0.7, 26)}, Bassin=(5, 0, 7, -0.35, -1.45, 0.35), Poitrine=(4, 0, 7), Cou=(-16, -12, 0), Cou2=(-16, -8, 0), Tete=(4, -6, -8), Machoire=(4, 0, 0))
    ad = pose(pd, {"@PatteAvD": (0, 0, 0)}, Bassin=(-3, 0, -3, 0, -1.5, 0), Poitrine=(-4, 0, -3), Tete=(8, 0, 4))
    dresse = pose(PLANTES, AILES_HAUTES, Bassin=(7, 0, 0, 0, 0.05, 0.4), Colonne=(5, 0, 0), Poitrine=(8, 0, 0), Cou=(14, 0, 0), Cou2=(8, 0, 0), Cou3=(-4, 0, 0), Tete=(4, 0, 0), Machoire=(6, 0, 0), Queue1=(8, 0, 0), Queue2=(6, 0, 0), Queue3=(0, 0, 0),
                  GraineG=(0, 9, 18, -0.14, 0, 0), GraineD=(0, -9, -18, 0.14, 0, 0))
    rugit = pose(PLANTES, miroir({"AileG": (4, -6, -30), "BoutAileG": (0, -4, -18), "RameauMiG": (0, 0, -8), "RameauBasG": (0, 0, 4)}), Bassin=(-3, 0, 0, 0, -0.5, -0.4), Colonne=(-2, 0, 0), Poitrine=(-2, 0, 0), Cou=(-14, 0, 0), Cou2=(-10, 0, 0),
                 Cou3=(6, 0, 0), Tete=(20, 0, 0), Machoire=(-25, 0, 0), Queue1=(6, 0, 0), Queue2=(6, 0, 0), Queue3=(4, 0, 0), GraineG=(0, 5, 10, -0.08, 0, 0), GraineD=(0, -5, -10, 0.08, 0, 0))
    T = 5.0
    return {"duree": T, "boucle": False, "reperes": {"prepare": 0.0, "arrache_g": 1.25, "arrache_d": 1.95, "impact": 3.05, "fin": T},
            "cles": lucioles(T) + tremble(0, 0.9, souche, {"Bassin": (0, 0, 0.7, 0.05, 0, 0), "AileG": (0, 0, 2.5), "AileD": (0, 0, 2.5)}, 9)
            + [(1.05, eveil, "lourd"), (1.3, pg, "lourd"), (1.55, ag, "sortie"), (1.75, ag, "lourd"), (2.0, pd, "lourd"), (2.25, ad, "sortie"), (2.4, ad, "doux"), (2.85, dresse, "vif"), (3.1, rugit, "doux")]
            + tremble(3.25, 4.2, rugit, {"Tete": (1.5, 3, 2), "Machoire": (3, 0, 0), "Cou": (0, 1.5, 0), "AileG": (0, 0, 3), "AileD": (0, 0, -3)}, 9)
            + [(T, dict(PLANTES), "doux"), (T, {}, "doux")], "suite": SOUPLES}


def colere():
    """Phase 2 : il s'ébroue de rage, ses feuilles rougissent et tombent, et il martèle le sol."""
    ploie = pose(PLANTES, Bassin=(-4, 0, 0, 0, -0.9, 0.3), Colonne=(-3, 0, 0), Poitrine=(-5, 0, 0), Cou=(-24, 0, 0), Cou2=(-18, 0, 0), Cou3=(-4, 0, 0), Tete=(10, 0, 0), Machoire=(18, 0, 0), Queue1=(8, 0, 0), Queue2=(4, 0, 0),
                 **miroir({"AileG": (0, 24, 10), "BoutAileG": (0, 10, 10), "RameauMiG": (0, 6, 8), "RameauBasG": (0, 4, 6)}))
    ebroue = tremble(0.45, 1.35, ploie, {"Bassin": (0, 0, 3.5, 0.12, 0, 0), "Poitrine": (0, 5, 7), "Cou": (0, 9, 6), "Cou2": (0, 7, 0), "Tete": (0, 9, 14), "AileG": (0, 6, 16), "AileD": (0, 6, 16), "BoutAileG": (0, 0, 14), "BoutAileD": (0, 0, 14), "Queue1": (0, 12, 0), "Queue2": (0, 16, 0)}, 9)
    rugit = pose(PLANTES, miroir({"AileG": (6, 0, -40), "BoutAileG": (0, 0, -22), "RameauMiG": (0, 0, -10), "RameauBasG": (0, 0, 4)}), Bassin=(9, 0, 0, 0, -0.2, 0.5), Colonne=(5, 0, 0), Poitrine=(9, 0, 0), Cou=(12, 0, 0), Cou2=(6, 0, 0), Cou3=(4, 0, 0),
                 Tete=(12, 0, 0), Machoire=(-25, 0, 0), Queue1=(12, 0, 0), Queue2=(8, 0, 0), GraineG=(0, 12, 24, -0.2, 0, 0), GraineD=(0, -12, -24, 0.2, 0, 0))
    leve = pose(rugit, {"@PatteAvD": (0.2, 1.9, -0.8, 24)}, Bassin=(8, 0, 6, -0.3, -0.4, 0.45), Poitrine=(8, -5, 6), Cou=(-2, 6, 0), Cou2=(-4, 4, 0), Tete=(6, 0, 0), Machoire=(-10, 0, 0))
    pied = pose(leve, AILES_BASSES, {"@PatteAvD": (0, 0, 0)}, Bassin=(-5, 0, -2, 0, -1.0, -0.4), Poitrine=(-5, 0, -2), Cou=(-16, 0, 0), Cou2=(-10, 0, 0), Tete=(18, 0, 0), Machoire=(-20, 0, 0))
    T = 3.6
    return {"duree": T, "boucle": False, "reperes": {"prepare": 0.0, "impact": 1.6, "martele": 2.65, "fin": T},
            "cles": lucioles(T) + [(0, pose(PLANTES), "doux"), (0.4, ploie, "doux")] + ebroue + [(1.6, rugit, "doux")] + tremble(1.7, 2.15, rugit, {"Tete": (2, 3, 2), "AileG": (0, 0, 4), "AileD": (0, 0, -4)}, 5)
            + [(2.42, leve, "lourd"), (2.65, pied, "sortie"), (2.95, pied, "doux"), (T, dict(PLANTES), "doux"), (T, {}, "doux")], "suite": SOUPLES}


def touche():
    T = 0.7
    coup = pose(PLANTES, miroir({"AileG": (0, 16, -12), "BoutAileG": (0, 8, -8)}), Bassin=(3, 0, 2, 0, -0.35, 0.5), Colonne=(3, 0, 0), Poitrine=(5, 5, 3), Cou=(10, 8, 0), Cou2=(6, 8, 0), Cou3=(0, 6, 0), Tete=(-6, 12, 10), Machoire=(-12, 0, 0), Queue1=(4, -8, 0), Queue2=(4, -10, 0),
                GraineG=(0, 0, -2, 0.03, 0, 0), GraineD=(0, 0, 2, -0.03, 0, 0), Graine=(0, 0, 0, 0, 0, 0.14))
    return {"duree": T, "boucle": False, "cles": lucioles(T, 0) + [(0, pose(PLANTES), "vif"), (0.12, coup, "doux"), (0.32, pose(coup, Cou=(4, -3, 0), Tete=(2, -4, -4), Machoire=(4, 0, 0), Poitrine=(1, -1, -1)), "doux"), (T, dict(PLANTES), "doux"), (T, {}, "doux")], "suite": SOUPLES}


# ---------------------------------------------------------------------------------------------------------------- mort
def _rot(rx, ry, rz):
    a, b, c = (math.radians(x) for x in (rx, ry, rz))
    return Matrix.Rotation(b, 3, "Y") @ Matrix.Rotation(a, 3, "X") @ Matrix.Rotation(c, 3, "Z")


def _euler(R):
    rx = math.asin(max(-1, min(1, -R[1][2])))
    return [math.degrees(x) for x in (rx, math.atan2(R[0][2], R[2][2]), math.atan2(R[1][0], R[1][1]))]


def _pivots():
    try:
        with open(_RIG, encoding="utf-8") as f:
            return {a["nom"]: V(a["pivot"]) for a in json.load(f)["articulations"]}
    except (OSError, ValueError):
        return None


def mort():
    P = _pivots()
    T = 7.0
    vacille = pose(PLANTES, Bassin=(3, 0, 5, -0.3, -0.5, 0.4), Colonne=(2, 0, 2), Poitrine=(6, 0, 4), Cou=(14, -6, 0), Cou2=(8, -6, 0), Cou3=(0, 0, 0), Tete=(4, -8, -10), Machoire=(-16, 0, 0), Barbe=(10, 0, 0), Queue1=(6, 8, 0), Queue2=(4, 10, 0), **miroir({"AileG": (0, 8, -18), "BoutAileG": (0, 0, -14)}))
    genoux = pose(PLANTES, Bassin=(-7, 0, -3, 0.1, -1.7, 0.1), Colonne=(-3, 0, 0), Poitrine=(-4, 0, -3), Cou=(-12, 6, 0), Cou2=(-8, 6, 0), Cou3=(0, 4, 0), Tete=(-8, 6, 8), Machoire=(6, 0, 0), Barbe=(16, 0, 0), Queue1=(4, 4, 0), Queue2=(2, 6, 0), **miroir({"AileG": (0, 14, 14), "BoutAileG": (0, 8, 16)}))
    # le corps ne bouge plus après cette pose : la graine et l'arbre sont calculés par rapport à elle
    gisant = pose({"@PatteAvG": (-1.0, 0, -0.9), "@PatteAvD": (1.0, 0, -0.6), "@PatteArG": (-0.8, 0, 0.3), "@PatteArD": (0.9, 0, 0.5)}, Bassin=(-1.5, 0, 0, 0, -2.72, 0.2), Colonne=(-1, 0, 0), Poitrine=(-1, 0, 0),
                  Cou=(-73, -16, 0), Cou2=(-56, -20, 0), Cou3=(-8, -16, 0), Tete=(108, -6, -14), Machoire=(14, 0, 0), Barbe=(88, 0, 0), Queue1=(16, 8, 0), Queue2=(8, 14, 0), Queue3=(4, 14, 0), Queue4=(-8, 10, 0),
                  **miroir({"AileG": (-8, 26, 36), "BoutAileG": (0, 6, 20), "RameauMiG": (0, 6, 2), "RameauBasG": (0, 6, -18)}))
    rebond = pose(gisant, Bassin=(-0.5, 0, 0, 0, -2.6, 0.2), Cou=(-69, -16, 0), Tete=(108, -6, -14))
    tc = 2.55                                                        # le corps est posé
    cles = [(0, pose(PLANTES), "vif"), (0.35, vacille, "doux"), (0.8, pose(vacille, Bassin=(2, 0, -4, 0.3, -0.7, 0.2), Tete=(0, 6, 8), Cou=(8, 6, 0)), "doux"), (1.45, genoux, "doux"), (1.7, genoux, "lourd"),
                                (2.2, gisant, "sortie"), (2.33, rebond, "entree"), (tc, gisant, "doux"), (T, gisant, "doux")]
    # les lucioles descendent veiller sur la graine
    cles += [(0, {"LuciolesA": (0, 0, 0), "LuciolesB": (0, 0, 0)}, "lineaire"), (2.5, {"LuciolesA": (0, 110, 0, 0, -1.0, 0), "LuciolesB": (0, -110, 0, 0, -1.4, 0)}, "doux"),
             (T, {"LuciolesA": (0, 300, 0, 0, -3.6, -4.0), "LuciolesB": (0, -300, 0, 0, -4.2, -4.0)}, "lineaire")]
    if not P:
        return {"duree": T, "boucle": False, "cles": cles, "suite": SOUPLES}

    # --- cinématique : matrices monde de Poitrine et Colonne dans la pose « gisant »
    R, O = Matrix.Identity(3), V((0, 0, 0))
    monde, avant = {}, "Racine"
    for n in ("Bassin", "Colonne", "Poitrine"):
        v = tuple(gisant[n]) + (0,) * 6
        O = O + R @ (P[n] - P[avant] + V(v[3:6]))
        R = R @ _rot(*v[:3])
        monde[n], avant = (R.copy(), O.copy()), n

    def local(parent, n, Rm, pm):
        Rp, Op = monde[parent]
        r = Rp.transposed() @ Rm
        t = Rp.transposed() @ (pm - Op) - (P[n] - P[parent])
        return (*_euler(r), *t)
    RP, OP = monde["Poitrine"]
    depart = OP + RP @ (P["Graine"] - P["Poitrine"])
    HAUT = 1.13                                                      # centre de la graine dressée sur sa pointe
    r = 0.95                                                         # rayon de la graine couchée
    arrivee = V((-4.6, 0, depart.z - 4.6))                           # devant lui, du côté libre (la tête tombe à droite)
    t1, t2, t3, t4 = 2.7, 4.3, 4.75, 5.0                             # sort, s'arrête, se redresse, s'ouvre
    dous = lambda x: x * x * (3 - 2 * x)
    cap = math.degrees(math.atan2(-(arrivee.x - depart.x), -(arrivee.z - depart.z)))
    long = math.hypot(arrivee.x - depart.x, arrivee.z - depart.z)
    for i in range(round(t1 * IPS), round(T * IPS) + 1):
        t = i / IPS
        u = min(1.0, (t - t1) / (t2 - t1))
        s = 1 - (1 - u) ** 2.2                                       # lancée puis freinée par l'herbe
        p = depart.lerp(arrivee, s)
        p.x = depart.x + (arrivee.x - depart.x) * s ** 1.7            # tout droit hors de la cage, puis elle dévie
        chute = min(1.0, (t - t1) / 0.45)
        y = depart.y + (r - depart.y) * (chute ** 2)
        if 0.45 <= t - t1 < 0.75:                                    # un petit rebond
            y = r + 0.28 * math.sin(math.pi * (t - t1 - 0.45) / 0.3)
        couche = 90 * dous(min(1.0, (t - t1) / 0.4))
        roule = -math.degrees(long * s / r)
        if t > t2:                                                   # elle bascule et se dresse, pointe en haut
            q = min(1.0, (t - t2) / (t3 - t2))
            q = 1 + 2.7 * (q - 1) ** 3 + 1.7 * (q - 1) ** 2
            couche, y = 90 * (1 - q), r + (HAUT - r) * q
            fin = -360 * math.ceil(long / r / math.tau)
            roule = roule + (fin - roule) * min(1.0, max(0.0, q))
        d = {"Graine": local("Poitrine", "Graine", _rot(0, cap, 0) @ _rot(roule, 0, couche), V((p.x, y, p.z)))}
        o = dous(min(1.0, max(0.0, (t - t4) / 0.6)))
        d["GraineG"], d["GraineD"] = (0, 0, 46 * o, -0.1 * o, 0.5 * o, 0), (0, 0, -46 * o, 0.1 * o, 0.5 * o, 0)
        if t >= t4:                                                  # l'arbre sort de terre au milieu des deux lobes
            q = min(1.0, (t - t4 - 0.1) / 1.35)
            q = max(0.0, q)
            q = 1 + 1.9 * (q - 1) ** 3 + 0.9 * (q - 1) ** 2
            dresse = _rot(0, 150 * (1 - q), 0) @ _rot(_INCLINE, 0, 0)
            d["Arbre"] = local("Colonne", "Arbre", dresse, V((p.x, -3.9 + 5.2 * q, p.z)))
        else:
            d["Arbre"] = (0, 0, 0)
        cles.append((t, d, "lineaire"))
    return {"duree": T, "boucle": False, "cles": cles, "reperes": {"prepare": 0.0, "graine": t1, "impact": 2.2, "arbre": t4, "fin": T}}


_INCLINE = -90 - math.degrees(math.atan(0.26))                       # l'arbre est couché vers l'arrière dans le tronc : on le relève

ANIMATIONS = {"repos": repos(), "marche": marche(), "course": course(), "attaque": attaque(), "speciale": speciale(), "touche": touche(), "mort": mort(),
              "apparition": apparition(), "ultime": ultime(), "colere": colere()}
for _a in ANIMATIONS.values():
    queue_leve(_a)


# ---------------------------------------------------------------------------------------------------------------- effets
SPORE, VERT, SEVE = (155, 211, 90), (124, 255, 178), (60, 110, 55)
TERRE, BOIS, ROUGE, ROUILLE = (109, 76, 47), (53, 36, 26), (176, 58, 40), (214, 120, 52)


def c(kind, anchor, joint, repere, texture, color, size, duration, color2=None, offset=(0, 0, 0), **k):
    d = {"kind": kind, "anchor": anchor, "joint": joint, "offset": offset, "repere": repere, "texture": texture, "color": color, "size": size, "duration": duration}
    if color2:
        d["color2"] = color2
    d.update(k)
    if repere is None:
        d.pop("repere")
    return d


EFFETS = {
    "aura_" + ID: {"layers": [
        c("aura", "caster", "Graine", None, "orb", VERT, 0.7, 2.6, SPORE, count=8, speed=1.2, loop=True),
        c("aura", "caster", "Poitrine", None, "leaf", SPORE, 0.5, 4.0, SEVE, (0, 3.0, 1.0), count=5, speed=1.5, loop=True)]},
    "attack_" + ID: {"layers": [
        c("flash", "caster", "Graine", "prepare", "orb", VERT, 5, 0.9, delay=0.2),
        c("burst", "caster", "Tete", "impact", "smoke", SPORE, 2.2, 1.0, SEVE, (0, -1.5, -7.5), count=26, speed=8),
        c("projectile", "caster", "Machoire", "impact", "orb", VERT, 2.4, 0.5, SPORE, (0, -0.2, -2.4), count=20, speed=40),
        c("decal", "target", "Racine", "impact", "smoke", SEVE, 12, 1.8, delay=0.35)]},
    "special_" + ID: {"motif": {"family": "seisme", "variant": "crater", "color": TERRE, "color2": SPORE, "tempo": 0.8, "big": True, "boss": True}, "layers": [
        c("ring", "ground", "Racine", "prepare", "rune", SPORE, 22, 1.35),
        c("shockwave", "ground", "Racine", "impact", "smoke", TERRE, 26, 0.7),
        c("burst", "ground", "Racine", "impact", "shard", BOIS, 2.4, 0.9, TERRE, count=44, speed=22),
        c("burst", "ground", "Racine", "impact", "leaf", SPORE, 1.0, 1.2, SEVE, delay=0.12, count=20, speed=14),
        c("shake", "caster", "Racine", "impact", "smoke", TERRE, 1.2, 0.45)]},
    "ultimate_" + ID: {"motif": {"family": "pluie", "variant": "eclats", "color": VERT, "color2": SPORE, "tempo": 1.4, "big": True, "boss": True, "ultimate": True}, "layers": [
        c("flash", "caster", "Graine", "impact", "orb", VERT, 7, 0.5),
        c("burst", "caster", "Poitrine", "impact", "leaf", SPORE, 1.3, 1.6, SEVE, (0, 3, 0), count=50, speed=20),
        c("ring", "ground", "Racine", "impact", "rune", VERT, 30, 2.6),
        c("burst", "area", "Racine", "pluie", "orb", VERT, 1.6, 1.4, SPORE, (0, 11, -9), count=30, speed=12),
        c("shockwave", "target", "Racine", "pluie", "spark", SPORE, 10, 0.6, delay=0.5)]},
    "death_" + ID: {"layers": [
        c("shockwave", "ground", "Racine", "impact", "smoke", TERRE, 20, 0.8),
        c("burst", "caster", "Bassin", "impact", "leaf", ROUILLE, 1.1, 2.2, SEVE, (0, 2, 0), count=36, speed=8),
        c("flash", "caster", "Graine", "graine", "orb", VERT, 6, 0.5),
        c("column", "caster", "Graine", "arbre", "orb", VERT, 4, 1.6, SPORE),
        c("burst", "caster", "Graine", "arbre", "leaf", SPORE, 0.8, 1.8, VERT, (0, 1.5, 0), count=24, speed=4)]},
    "entree_" + ID: {"animation": "apparition", "layers": [
        c("burst", "ground", "PatteAvG", "arrache_g", "smoke", TERRE, 2.4, 0.9, BOIS, count=18, speed=9),
        c("burst", "ground", "PatteAvD", "arrache_d", "smoke", TERRE, 2.4, 0.9, BOIS, count=18, speed=9),
        c("burst", "ground", "Racine", "impact", "shard", BOIS, 1.8, 1.0, TERRE, count=30, speed=18),
        c("shockwave", "ground", "Racine", "impact", "smoke", TERRE, 28, 0.9),
        c("shake", "caster", "Racine", "impact", "smoke", TERRE, 1.5, 0.8)]},
    "colere_" + ID: {"animation": "colere", "layers": [
        c("burst", "caster", "BoutAileG", "prepare", "leaf", ROUGE, 1.0, 2.4, ROUILLE, (-2, 0, 0), delay=0.5, count=26, speed=6),
        c("burst", "caster", "BoutAileD", "prepare", "leaf", ROUGE, 1.0, 2.4, ROUILLE, (2, 0, 0), delay=0.5, count=26, speed=6),
        c("flash", "caster", "Graine", "impact", "orb", ROUILLE, 6, 0.5),
        c("shockwave", "ground", "PatteAvD", "martele", "smoke", TERRE, 16, 0.6),
        c("shake", "caster", "Racine", "martele", "smoke", TERRE, 1.3, 0.4)]},
}
