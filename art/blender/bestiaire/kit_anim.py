"""Kit du bestiaire, 5/6 : animations. Échantillonne les clés de l'auteur (30 par seconde), pose les pieds (IK), colle au sol, fait suivre les
parties souples, réduit en clés linéaires, écrit animations.json et animations.rbxmx, relit le fichier Roblox et compare, puis filme.

Tout ici est dans le repère du jeu (X droite, Y haut, avant -Z). Convention Motor6D du contrat : monde(enfant) = monde(parent) * C0 * Transform,
C0 = translation des pivots, C1 = identité ; Transform = CFrame.new(t) * CFrame.fromOrientation(rx, ry, rz), c'est-à-dire Ry * Rx * Rz."""
import json
import math
import os
import subprocess
import xml.etree.ElementTree as ET

import numpy as np
from PIL import Image, ImageDraw

import kit_rendu as rendu

B2J = np.array([[-1.0, 0, 0], [0, 0, 1], [0, 1, 0]])                # Blender -> jeu ; sa transposée fait l'inverse
IPS = 30
PIEDS = ("Pied", "PatteAv", "PatteAr")


def rot(rx, ry, rz):
    """CFrame.fromOrientation (degrés) : Ry * Rx * Rz."""
    a, b, c = (math.radians(v) for v in (rx, ry, rz))
    X = np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])
    Y = np.array([[math.cos(b), 0, math.sin(b)], [0, 1, 0], [-math.sin(b), 0, math.cos(b)]])
    Z = np.array([[math.cos(c), -math.sin(c), 0], [math.sin(c), math.cos(c), 0], [0, 0, 1]])
    return Y @ X @ Z


def euler(R):
    """Inverse de rot, en degrés."""
    rx = math.asin(max(-1, min(1, -R[1, 2])))
    if abs(R[1, 2]) < 0.99999:
        return [math.degrees(v) for v in (rx, math.atan2(R[0, 2], R[2, 2]), math.atan2(R[1, 0], R[1, 1]))]
    return [math.degrees(v) for v in (rx, math.atan2(-R[2, 0], R[0, 0]), 0.0)]


def quat(R):
    w = math.sqrt(max(0, 1 + R[0, 0] + R[1, 1] + R[2, 2])) / 2
    x = math.copysign(math.sqrt(max(0, 1 + R[0, 0] - R[1, 1] - R[2, 2])) / 2, R[2, 1] - R[1, 2])
    y = math.copysign(math.sqrt(max(0, 1 - R[0, 0] + R[1, 1] - R[2, 2])) / 2, R[0, 2] - R[2, 0])
    z = math.copysign(math.sqrt(max(0, 1 - R[0, 0] - R[1, 1] + R[2, 2])) / 2, R[1, 0] - R[0, 1])
    q = np.array([w, x, y, z])
    return q / np.linalg.norm(q)


def dequat(q):
    w, x, y, z = q
    return np.array([[1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)], [2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)],
                     [2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)]])


# ------------------------------------------------------------------ easings
def _rebond(x):
    for a, b, c in ((1 / 2.75, 0, 0), (2 / 2.75, 1.5 / 2.75, 0.75), (2.5 / 2.75, 2.25 / 2.75, 0.9375), (9, 2.625 / 2.75, 0.984375)):
        if x < a:
            return 7.5625 * (x - b) ** 2 + c


EASING = {
    "lineaire": lambda x: x, "doux": lambda x: x * x * (3 - 2 * x), "entree": lambda x: x * x, "sortie": lambda x: 1 - (1 - x) ** 2,
    "vif": lambda x: 1 - (1 - x) ** 4, "lourd": lambda x: x ** 3, "tenu": lambda x: 0.0 if x < 1 else 1.0, "rebond": _rebond,
    "elastique": lambda x: 1 if x >= 1 else 1 - 2 ** (-9 * x) * math.cos(x * 5 * math.pi),
    "depasse": lambda x: 1 + 2.70158 * (x - 1) ** 3 + 1.70158 * (x - 1) ** 2,
}
SYNONYMES = {
    "linear": "lineaire", "linéaire": "lineaire", "lin": "lineaire", "sine": "doux", "sineinout": "doux", "inout": "doux", "easeinout": "doux", "smooth": "doux",
    "in": "entree", "easein": "entree", "quadin": "entree", "sinein": "entree", "entrée": "entree", "cubicin": "lourd", "accelere": "entree",
    "out": "sortie", "easeout": "sortie", "quadout": "sortie", "sineout": "sortie", "ralentit": "sortie", "cubicout": "vif", "quartout": "vif", "quintout": "vif",
    "expoout": "vif", "rapide": "vif", "frappe": "vif", "sec": "vif", "brusque": "vif", "expoin": "lourd", "constant": "tenu", "pas": "tenu", "tenir": "tenu",
    "bounce": "rebond", "bounceout": "rebond", "elastic": "elastique", "elasticout": "elastique", "élastique": "elastique", "back": "depasse", "backout": "depasse",
    "dépasse": "depasse", "cubic": "doux", "cubicinout": "doux", "quad": "doux", "quadinout": "doux", "quart": "doux", "expo": "doux", "backinout": "depasse",
}


def nom_easing(e, dire, vus=set()):
    if e is None:
        return "doux"
    k = str(e).lower().replace("_", "").replace("-", "").replace(" ", "").replace(".", "")
    k = SYNONYMES.get(k, k)
    if k not in EASING:
        if k not in vus:
            vus.add(k)
            dire("avis", f"easing inconnu « {e} » : « doux » à la place")
        return "doux"
    return k


class Anim:
    pass


class Squelette:
    def __init__(self, S, m, squelette):
        self.noms = ["Racine"] + [n for n, _ in squelette]
        self.i = {n: k for k, n in enumerate(self.noms)}
        self.par = [-1] + [self.i[p] for _, p in squelette]
        self.piv = np.array([B2J @ np.array(m.pivots[n]) for n in self.noms])
        self.c0 = np.array([self.piv[k] - self.piv[p] if p >= 0 else self.piv[k] for k, p in enumerate(self.par)])
        self.pts, self.enfants = {}, {k: [] for k in range(len(self.noms))}
        for k, p in enumerate(self.par):
            if p >= 0:
                self.enfants[p].append(k)
        for a, n in enumerate(S.arts):
            if n in self.i:
                X = np.unique(np.round(S.P[S.art == a].reshape(-1, 3), 4), axis=0) @ B2J.T
                self.pts[self.i[n]] = X - self.piv[self.i[n]]
        self.pts_sol = {k: X for k, X in self.pts.items() if self.noms[k] not in S.cachees}
        self.art2j = np.array([self.i.get(n, 0) for n in S.arts])

    def fk(self, R, T):
        """Locaux (nb, 3, 3), (nb, 3) -> monde."""
        W, P = np.zeros_like(R), np.zeros_like(T)
        for k, p in enumerate(self.par):
            if p < 0:
                W[k], P[k] = R[k], self.c0[k] + T[k]
            else:
                W[k], P[k] = W[p] @ R[k], P[p] + W[p] @ (self.c0[k] + T[k])
        return W, P

    def bas(self, W, P, tout=False, portant=False):
        """Point le plus bas ; sans les objets posés à part (« &Objet ») ni leurs enfants, sauf `tout`. portant : sans les parties de SOUPLES."""
        return min((X @ W[k][1]).min() + P[k][1] for k, X in self.pts_sol.items()
                   if (tout or not self._dans(k, self.objets)) and not (portant and self.noms[k].startswith(self.souples)))

    objets = frozenset()
    mous = ("Barbe", "Cape", "Voile", "Fiole")                    # jamais un appui pour le contrôle « en l'air »
    souples = ()

    def bout(self, k):
        """Point piloté par « @ » : le pivot (cheville, poignet), ou la pointe pour un tarse."""
        if "Tarse" in self.noms[k] and k in self.pts:
            X = self.pts[k]
            return self.piv[k] + X[X[:, 1] <= X[:, 1].min() + 0.02].mean(0)
        return self.piv[k]

    def _dans(self, k, s):
        while k >= 0:
            if k in s:
                return True
            k = self.par[k]
        return False


def _pas(d, u):
    """Trajet d'un pied pour u = phase 0..1 du cycle : appui (recule à vitesse constante), puis vol. -> (dx, dy, dz, rx)."""
    f, app = d["foulee"], d.get("appui", 0.6)
    u %= 1.0
    if u < app:
        z, y, r = f * (u / app - 0.5), 0.0, 0.0
        bout = (u / app - 0.72) / 0.28
        if bout > 0:                                             # le talon se lève avant de quitter le sol
            r = -d.get("cheville", 22) * bout ** 1.5
    else:
        s = (u - app) / (1 - app)
        # raccord de vitesse avec l'appui aux deux bouts (Hermite)
        v = f / app * (1 - app)
        h = s * s * (3 - 2 * s)
        z = f * (0.5 - h) + v * (s * (1 - s) ** 2 + s * s * (s - 1))
        y = d.get("leve", 0.3) * math.sin(math.pi * s) ** 1.2
        c = d.get("cheville", 22)
        r = -c * (1 - s) ** 2 * (1 + 1.2 * s) + 0.7 * c * math.sin(math.pi * s) * s
    return z, y, r


def _pistes(cles, duree, boucle, dire, nom):
    """[(t, {joint: valeurs}, easing)] -> {joint: [(t, valeurs(6), easing)]}."""
    P = {}
    cles = sorted(((float(c[0]), dict(c[1]), nom_easing(c[2] if len(c) > 2 else None, dire)) for c in cles), key=lambda c: c[0])
    vus = {j for _, d, _ in cles for j in d}
    bouts = [c for c in cles if c[0] >= duree - 1e-6]
    for j in vus:
        piste = [(t, np.array(list(d[j]) + [0.0] * (6 - len(d[j])), float), e) for t, d, e in cles if j in d]
        e0 = next((e for t, _, e in cles if t <= 1e-6), "doux")
        if piste[0][0] > 1e-6:
            piste.insert(0, (0.0, np.zeros(6), e0))
        if piste[-1][0] < duree - 1e-6:
            if boucle:
                piste.append((duree, piste[0][1], "doux"))
            elif bouts and nom != "mort" and all(x[0] in "@&" for x in bouts[-1][1]):
                piste.append((duree, np.zeros(6), "doux"))      # clé finale vide (ou pieds et objets seulement) = pose de repos
            else:
                piste.append((duree, piste[-1][1], "doux"))
        if boucle and np.abs(piste[0][1] - piste[-1][1]).max() > 0.01:
            dire("ERREUR", f"{nom} : la boucle ne se referme pas sur {j} ({piste[0][1].round(1).tolist()} -> {piste[-1][1].round(1).tolist()})")
        P[j] = piste
    return P


def _lire(piste, t):
    for k in range(len(piste) - 1, -1, -1):
        if t >= piste[k][0] - 1e-9:
            break
    if k == len(piste) - 1:
        return piste[k][1]
    (a, va, e), (b, vb, _) = piste[k], piste[k + 1]
    return va + (vb - va) * EASING[e](min(1.0, (t - a) / max(b - a, 1e-9)))


def _ik(sq, W, P, R, T, bout, cible, Rb, sorties):
    """Amène l'articulation `bout` (Pied, Main, Patte) en `cible` (repère du modèle), orientée selon Rb (ou libre), en pliant ses deux parents."""
    nom = sq.noms[bout]
    pied = nom.startswith(PIEDS)
    tarse = "Tarse" in nom                                       # patte d'insecte ou de crabe : la cible est la pointe du tarse
    g = bout if tarse else sq.par[bout]
    h = sq.par[g]
    p = sq.par[h]
    a0, g0, h0 = sq.bout(bout), sq.piv[g], sq.piv[h]
    if tarse:
        Rb = None
    if pied and bout in sq.pts and Rb is not None:               # la semelle ne passe pas sous le sol quand la cheville tourne
        cible = cible + (0, max(0.0, -((sq.pts[bout] @ Rb[1]).min() + cible[1])), 0)
    H = P[p] + W[p] @ (sq.c0[h] + T[h])
    L1, L2 = np.linalg.norm(g0 - h0), np.linalg.norm(a0 - g0)
    u0 = (a0 - h0) / np.linalg.norm(a0 - h0)
    pole = (g0 - h0) - u0 * (g0 - h0).dot(u0)
    if np.linalg.norm(pole) < 0.06 * (L1 + L2):                  # membre droit au repos : genou vers l'avant, coude vers l'arrière
        av = np.array([0, 0, -1.0 if pied else 1.0])
        pole = pole + (av - u0 * av.dot(u0)) * 0.2 * (L1 + L2)
    pole /= np.linalg.norm(pole)
    D = cible - H
    d = np.linalg.norm(D)
    sorties["tendu"] = max(sorties.get("tendu", 0), d - (L1 + L2))
    dl = min(max(d, abs(L1 - L2) * 1.02 + 1e-4), (L1 + L2) * 0.9995)
    u = D / max(d, 1e-9)
    v = W[p] @ R[h] @ pole if R is not None else pole
    v = v - u * v.dot(u)
    v /= max(np.linalg.norm(v), 1e-9)
    x = (L1 * L1 - L2 * L2 + dl * dl) / (2 * dl)
    y = math.sqrt(max(0.0, L1 * L1 - x * x))
    K = H + u * x + v * y
    A = H + u * dl

    def base(d1, n):
        d1 = d1 / np.linalg.norm(d1)
        n = n - d1 * n.dot(d1)
        n /= np.linalg.norm(n)
        return np.stack([d1, n, np.cross(d1, n)], 1)
    n0, n1 = np.cross(u0, pole), np.cross(u, v)
    Wh = base(K - H, n1) @ base(g0 - h0, n0).T
    Wg = base(A - K, n1) @ base(a0 - g0, n0).T
    R[h] = W[p].T @ Wh
    R[g] = Wh.T @ Wg
    T[g] = 0
    if not tarse:
        T[bout] = 0
    if Rb is not None:
        R[bout] = Wg.T @ Rb


def _entre(Ra, Rb, w):
    qa, qb = quat(Ra), quat(Rb)
    q = qa * (1 - w) + (qb if qa.dot(qb) >= 0 else -qb) * w
    return dequat(q / np.linalg.norm(q))


def _vers(a, b):
    """Plus petite rotation qui amène la direction a sur b."""
    a, b = a / np.linalg.norm(a), b / np.linalg.norm(b)
    v, c = np.cross(a, b), a.dot(b)
    if c < -0.9999:
        u = np.cross(a, [1.0, 0, 0] if abs(a[0]) < 0.9 else [0, 1.0, 0])
        u /= np.linalg.norm(u)
        return 2 * np.outer(u, u) - np.eye(3)
    K = np.array([[0, -v[2], v[1]], [v[2], 0, -v[0]], [-v[1], v[0], 0]])
    return np.eye(3) + K + K @ K / (1 + c)


def _tenir(sq, R, T, main, tenues, objets, glisse, t, sorties):
    """« tient » : la main reste sur un objet posé (« &Objet »), avec un fondu de 0,18 s aux deux bouts de la tenue."""
    j = sq.i[main]
    for k in tenues:
        o, a, b = sq.i[k["objet"]], k.get("de", 0.0), k.get("a", 1e9)
        f = k.get("fondu", 0.18)
        w = min(1.0, max(0.0, (t - a) / f if a > 1e-6 else 1.0), max(0.0, (b - t) / f if b < k["duree"] - 1e-6 else 1.0))
        if w <= 0:
            continue
        w = w * w * (3 - 2 * w)
        Wo, Po = objets[o]
        W, P = sq.fk(R, T)
        g = sq.par[j]
        h = sq.par[g]
        if "point" in k:                                         # prise à la volée : la paume va sur le point, le poignet reste du côté de l'épaule
            pr = np.array(k.get("prise", (0, -0.3, 0)), float)
            q = Po + Wo @ (np.array(k["point"], float) + glisse - sq.piv[o])
            u = P[h] - q
            ax = Wo @ np.array(k.get("axe", (0, 1, 0)), float)
            u = u - ax * u.dot(ax) * 0.7
            cible = q + u / np.linalg.norm(u) * np.linalg.norm(pr)
            Rb = _vers(W[j] @ pr, q - cible) @ W[j]
        else:
            cible, Rb = Po + Wo @ (sq.piv[j] + glisse - sq.piv[o]), Wo
        R2, T2 = R.copy(), T.copy()
        _ik(sq, W, P, R2, T2, j, cible, Rb, sorties)
        for i in (h, g, j):
            R[i], T[i] = _entre(R[i], R2[i], w), T[i] * (1 - w) + T2[i] * w

def preparer(mod, S, m, squelette, dire):
    sq = Squelette(S, m, squelette)
    sq.anims = {}
    # SOUPLES (début des noms : liane, queue, cape...) : ne portent pas le corps, ni pour « coller » ni pour le contrôle ; MOUS : pour le contrôle seul
    liste = lambda n: tuple(getattr(mod, n, ())) if isinstance(getattr(mod, n, ()), (tuple, list)) else ()
    sq.souples = liste("SOUPLES")
    sq.mous += sq.souples + liste("MOUS")
    source = getattr(mod, "ANIMATIONS", {}) or {}
    if not source:
        dire("ERREUR", "aucune animation dans ANIMATIONS")
    voulues = ["repos", "marche", "attaque", "speciale", "touche", "mort"]
    rang = str(getattr(mod, "RANG", "")).lower()
    voulues += ["course"] if rang.startswith(("leg", "lég")) else ["apparition", "ultime", "colere"] if rang == "boss" else []
    manque = [a for a in voulues if a not in source]
    if manque and source:
        dire("ERREUR", f"animations manquantes : {', '.join(manque)}")
    aerien = mod.MORPHOTYPE in ("Volant", "Flottant")
    H = mod.HAUTEUR
    for nom, d in source.items():
        A = Anim()
        A.nom, A.duree, A.boucle = nom, float(d["duree"]), bool(d.get("boucle", False))
        A.reperes = {k: float(v) for k, v in (d.get("reperes") or {}).items()}
        A.tours = d.get("filmer", 2 if A.boucle and A.duree < 1.6 else 1)
        P = _pistes(d["cles"], A.duree, A.boucle, dire, nom)
        inconnus = [j for j in P if j.lstrip("@&") not in sq.i]
        if inconnus:
            dire("ERREUR", f"{nom} : articulations inconnues {', '.join(sorted(inconnus))}")
        suite = d.get("suite", {})
        for j, x in list(suite.items()):
            if j not in sq.i or any(s not in sq.i for s in x[0].split("+")):
                dire("ERREUR", f"{nom} : « suite » {j} <- {x[0]} : articulation inconnue")
                suite = {k: v for k, v in suite.items() if k != j}
        if any(t < 0 or t > A.duree + 1e-6 for t in A.reperes.values()):
            dire("ERREUR", f"{nom} : repère hors de la durée")
        if nom in ("attaque", "speciale", "ultime") or A.reperes:
            if not {"prepare", "impact", "fin"} <= set(A.reperes):
                dire("ERREUR", f"{nom} : repères prepare, impact et fin obligatoires")
            elif A.reperes["impact"] < 0.5:
                dire("ERREUR", f"{nom} : impact à {A.reperes['impact']} s (0,5 s au moins)")
        n = max(2, round(A.duree * IPS)) + 1
        temps = np.linspace(0, A.duree, n)
        pas = d.get("pas")
        ik = [j for j in P if j.startswith("@") and j[1:] in sq.i]
        if pas:
            ik += ["@" + j for j in pas["pieds"] if "@" + j not in ik and j[0] != "&"]
        poses = [j for j in P if j[0] == "&" and j[1:] in sq.i] + [j for j in (pas or {}).get("pieds", ()) if j[0] == "&" and j not in P]
        tient = {}
        for main, tenues in d.get("tient", {}).items():
            tenues = [dict(x, duree=A.duree) for x in (tenues if isinstance(tenues, (list, tuple)) else [tenues])]
            mal = [x["objet"] for x in tenues if main not in sq.i or "&" + x["objet"] not in poses]
            if mal:
                dire("ERREUR", f"{nom} : « tient » {main} : il faut une piste « &{mal[0]} » dans les clés")
            else:
                tient[main] = tenues
        sq.objets = {sq.i[j[1:]] for j in poses}
        coller = d.get("coller", not aerien and not any(j[1:].startswith(PIEDS) or "Tarse" in j for j in ik))
        vol = d.get("vol", [])
        locaux, sorties, corr = [], {}, []
        for t in temps:
            R, T = np.repeat(np.eye(3)[None], len(sq.noms), 0), np.zeros((len(sq.noms), 3))
            lu = lambda j, tt: _lire(P[j], tt) if j in P else np.zeros(6)
            for j, piste in P.items():
                if j in sq.i:
                    v = _lire(piste, t)
                    R[sq.i[j]], T[sq.i[j]] = rot(*v[:3]), v[3:]
            for j, x in suite.items():
                src, retard, gain = x[0].split("+"), float(x[1]), float(x[2])
                tt = t - retard
                tt = tt % A.duree if A.boucle else max(0.0, tt)
                e = sum((lu(s, tt)[:3] - lu(s, t)[:3]) for s in src) * gain
                R[sq.i[j]] = rot(*e) @ R[sq.i[j]]
            def cible_de(c):
                v = lu(c, t).copy()
                cle = c if c[0] == "&" else c[1:]
                if pas and cle in pas["pieds"]:
                    z, y, r = _pas(pas, t / A.duree + pas["pieds"][cle])
                    cote = pas.get("axe") == "x"
                    v += np.array([z if cote else 0, y, 0 if cote else z * pas.get("sens", 1), r if c[0] == "@" else 0, 0, 0])
                return v
            for c in ik:
                if c[1:] in tient:
                    continue
                j, v = sq.i[c[1:]], cible_de(c)
                W, Q = sq.fk(R, T)
                libre = not c[1:].startswith(PIEDS) and np.abs(v[3:]).max() < 1e-6
                _ik(sq, W, Q, R, T, j, sq.bout(j) + v[:3], None if libre else rot(*v[3:]), sorties)
            if coller or vol:
                b = sq.bas(*sq.fk(R, T), portant=True)
                libre = any(a <= t <= z for a, z in vol)
                c = max(0.0, -b) if libre else -b
                T[0, 1] += c
                corr.append(0 if libre else c)
            if poses:                                            # objets posés dans le repère du modèle, quoi que fassent leurs parents
                objets = {}
                for c in poses:
                    v = cible_de(c)
                    objets[sq.i[c[1:]]] = (rot(*v[3:]), sq.piv[sq.i[c[1:]]] + v[:3])
                for main, tenues in tient.items():
                    _tenir(sq, R, T, main, tenues, objets, lu("@" + main, t)[:3], t, sorties)
                for o, (Wo, Po) in objets.items():
                    W, Q = sq.fk(R, T)
                    p = sq.par[o]
                    R[o] = W[p].T @ Wo
                    T[o] = W[p].T @ (Po - Q[p]) - sq.c0[o]
            locaux.append((R, T))
        if corr:
            if max(abs(min(corr)), max(corr)) > 0.12 * H:
                dire("avis", f"{nom} : collé au sol avec une grosse correction ({min(corr):+.2f} à {max(corr):+.2f} stud)")
        if sorties.get("tendu", 0) > 0.03 * H:
            dire("avis", f"{nom} : un membre est trop court de {sorties['tendu']:.2f} stud pour atteindre sa cible (baisser le corps ou réduire l'écart)")
        A.temps = temps
        # Racine n'a pas de Motor6D : son mouvement passe dans ses enfants
        A.R, A.T = np.array([r for r, _ in locaux]), np.array([t for _, t in locaux])
        for k in sq.enfants[0]:
            for i in range(n):
                R0, T0, c = A.R[i, 0], A.T[i, 0], sq.c0[k]
                A.T[i, k] = R0 @ (c + A.T[i, k]) + T0 - c
                A.R[i, k] = R0 @ A.R[i, k]
        A.R[:, 0], A.T[:, 0] = np.eye(3), 0
        A.W, A.P = map(np.array, zip(*[sq.fk(r, t) for r, t in zip(A.R, A.T)]))
        _controler(sq, A, aerien, H, d, dire)
        sq.anims[nom] = A
        if S.cachees and nom in ("repos", "marche"):
            _bien_cachees(sq, S, A, dire)
    return sq


def _controler(sq, A, aerien, H, d, dire):
    bas = np.array([sq.bas(w, p) for w, p in zip(A.W, A.P)])
    objet = min(sq.bas(w, p, True) for w, p in zip(A.W, A.P)) if sq.objets else 0.0
    vol = d.get("vol", [])
    sol = np.array([not any(a <= t <= z for a, z in vol) for t in A.temps])
    A.bas = bas
    pire = min(bas.min(), objet)
    leve = bas[sol].max() if sol.any() and not aerien else 0
    ok = pire > -0.1 and leve < 0.1
    if A.nom in ("touche", "mort") and not aerien and sol.any():
        _en_l_air(sq, A, H, sol, dire)
    # glissement : trajet de chaque pied pendant qu'il touche le sol
    gliss, vit, qui = 0.0, [], ""
    pas = []
    for j, n in enumerate(sq.noms):
        if not (n.startswith(PIEDS) or "Tarse" in n) or j not in sq.pts or aerien:
            continue
        X = sq.pts[j]
        semelle = 0.012 * H                                      # même épaisseur de semelle pour choisir les points et pour juger l'appui
        ref = X[X[:, 1] <= X[:, 1].min() + semelle]
        q = np.einsum("tij,kj->tki", A.W[:, j], ref) + A.P[:, j][:, None]
        q0 = q[:, :, [0, 2]].mean(1)
        # appui : la semelle est à plat au sol, ou le pied touche par la pointe ou le talon sans se lever
        touche = q[:, :, 1].max(1) < max(0.0, X[:, 1].min() + sq.piv[j][1]) + semelle + 0.03
        for s in np.split(np.arange(len(q0)), np.flatnonzero(np.diff(touche.astype(int))) + 1):
            if touche[s[0]] and len(s) > 2:
                pas.append((n, A.temps[s], q0[s]))
    marche = A.nom in ("marche", "course") or d.get("pas")
    if marche and not aerien and not pas:
        a_pieds = any(x.startswith(PIEDS) or "Tarse" in x for x in sq.noms)
        dire("ERREUR" if a_pieds else "avis", f"{A.nom} : aucun appui trouvé, le glissement n'est pas mesuré" + ("" if a_pieds else " (pas de pied dans ce squelette)"))
    if marche and pas:
        axe = 0 if (d.get("pas") or {}).get("axe") == "x" else 1
        num = sum(((t - t.mean()) * (z[:, axe] - z[:, axe].mean())).sum() for _, t, z in pas)
        den = sum(((t - t.mean()) ** 2).sum() for _, t, _ in pas)
        A.vitesse = float(num / max(den, 1e-9))
    else:
        A.vitesse = 0.0
    for n, t, z in pas:
        w = z.copy()
        w[:, 0 if (d.get("pas") or {}).get("axe") == "x" else 1] -= A.vitesse * t
        g = np.linalg.norm(w - w.mean(0), axis=1).max()
        if g > gliss:
            gliss, qui = g, n
    lim = 0.10 if A.nom not in ("touche", "mort") else 0.6
    A.gliss = gliss
    creux = ""
    if pire <= -0.1:                                             # quelle pièce passe sous le sol, et quand
        t, j = min(((i, k) for i in range(len(A.temps)) for k in sq.pts_sol), key=lambda x: (sq.pts_sol[x[1]] @ A.W[x[0], x[1]][1]).min() + A.P[x[0], x[1]][1])
        creux = f" ({sq.noms[j]} à {A.temps[t]:.2f} s)"
    texte = f"{A.nom} ({A.duree:g} s{', boucle' if A.boucle else ''}) : sol {pire:+.3f}{creux} à {leve:+.3f}, glissement {gliss:.2f}{' ' + qui if gliss > lim else ''}"
    if marche:
        texte += f", vitesse sans glisser {abs(A.vitesse):.1f} studs/s"
        if A.vitesse < -0.05:
            dire("avis", f"{A.nom} : les pieds poussent vers l'avant, le monstre marcherait à reculons")
    dire("ok" if ok and gliss <= lim * max(1, H / 6.5) else "ERREUR", texte)
    A.boucle_ok = not A.boucle or (np.abs(A.R[0] - A.R[-1]).max() < 0.01 and np.abs(A.T[0] - A.T[-1]).max() < 0.01)
    if not A.boucle_ok:
        dire("ERREUR", f"{A.nom} : première et dernière image différentes")
    amp = max(np.abs(A.P - A.P[:1]).max(), 0)
    if amp < 0.004 * H:
        dire("avis", f"{A.nom} : presque immobile")


def _en_l_air(sq, A, H, sol, dire):
    """Touché et mort d'un monstre terrestre : le corps doit rester porté. Deux façons de flotter :
    rien de dur ne touche le sol (parties souples de MOUS mises à part), ou le bassin monte au-dessus de sa hauteur de repos, juché sur un bout de pied."""
    durs = [k for k in sq.pts_sol if not sq.noms[k].startswith(sq.mous) and not sq._dans(k, sq.objets)]
    B = np.array([[(sq.pts_sol[k] @ A.W[i, k][1]).min() + A.P[i, k][1] for k in durs] for i in range(len(A.temps))])
    m = np.where(sol, B.min(1), -9)
    lim, i = max(0.1, 0.01 * H), int(m.argmax())
    au_sol = lambda i: ", ".join(sq.noms[durs[k]] for k in np.argsort(B[i])[:4] if B[i, k] < lim) or "rien"
    dire("ok" if m[i] <= lim else "ERREUR", f"{A.nom} : corps au plus haut à {max(m[i], 0):.2f} stud du sol, à {A.temps[i]:.2f} s (permis {lim:.2f}), au sol à la fin : {au_sol(-1)}")
    b = sq.i.get("Bassin", sq.enfants[0][0])
    m = np.where(sol, A.P[:, b, 1] - sq.piv[b][1], -9)
    i = int(m.argmax())
    if m[i] > 0.05 * H:
        dire("ERREUR", f"{A.nom} : le corps monte de {m[i]:.2f} stud au-dessus de sa hauteur debout à {A.temps[i]:.2f} s, porté par {au_sol(i)} (permis {0.05 * H:.2f}) ; "
                       "baisser Bassin ou Racine, ou déclarer le saut avec « vol »")


def _bien_cachees(sq, S, A, dire):
    """Une pièce de CACHEES ne doit se voir d'aucun côté au repos ni en marche."""
    vus = 0
    for t in np.linspace(0, A.duree, 6):
        P = deformer(sq, S, A, t)[0]
        for lacet, tangage in ((0, 5), (60, 5), (120, 5), (180, 5), (240, 5), (300, 5), (0, 60), (180, 60), (0, -50), (180, -50)):
            cam = rendu.cadrer(S, lacet, tangage, 260, 260, zone=P)
            q, z, _ = cam.projeter(P)
            _, tri, _, _ = rendu.tramer(q, z, 260, 260)
            vus = max(vus, int(S.cache[tri].sum()))
    dire("ok" if vus <= 2 else "ERREUR", f"{A.nom} : pièces cachées ({', '.join(sorted(S.cachees))}) " + ("invisibles de tous côtés" if vus <= 2 else f"visibles ({vus} pixels sur 260 x 260)"))


def portees(sq):
    """Distance du pivot de chaque articulation au sommet le plus loin parmi elle et ses descendants (pose de repos)."""
    loin = np.zeros(len(sq.noms))
    for k, X in sq.pts.items():
        X, j = X + sq.piv[k], k
        while j is not None and j >= 0:
            loin[j] = max(loin[j], np.linalg.norm(X - sq.piv[j], axis=1).max())
            j = sq.par[j]
    return loin


def reduire(A, H, portee=None):
    """Clés linéaires par articulation : garde ce qu'il faut pour rester à moins de 0,0015 x hauteur, et d'un angle inverse à la portée
    de l'articulation (le bout de sa chaîne ne s'écarte pas de plus de 0,003 x hauteur, un quart de la limite du contrôle), 0,4 degré au plus."""
    tol = np.full(A.R.shape[1], 0.4) if portee is None else np.minimum(0.4, np.degrees(0.003 * H / np.maximum(portee, 1e-6)))
    A.cles = {}
    n = len(A.temps)
    Q = np.zeros((A.R.shape[1], n, 4))
    for j in range(A.R.shape[1]):
        for i in range(n):
            q = quat(A.R[i, j])
            Q[j, i] = -q if i and q.dot(Q[j, i - 1]) < 0 else q
        T = A.T[:, j]
        if np.abs(Q[j] - [1, 0, 0, 0]).max() < 1e-4 and np.abs(T).max() < 1e-4:
            continue
        garde, pile = {0, n - 1}, [(0, n - 1)]
        while pile:
            a, b = pile.pop()
            if b - a < 2:
                continue
            f = ((A.temps[a:b + 1] - A.temps[a]) / (A.temps[b] - A.temps[a]))[:, None]
            fin = Q[j, b] if Q[j, a].dot(Q[j, b]) >= 0 else -Q[j, b]   # le lecteur prend toujours le plus court chemin
            q = Q[j, a] * (1 - f) + fin * f
            q /= np.maximum(np.linalg.norm(q, axis=1), 1e-9)[:, None]
            er = 2 * np.degrees(np.arccos(np.clip(np.abs((q * Q[j, a:b + 1]).sum(1)), 0, 1))) / tol[j]
            et = np.linalg.norm(T[a] * (1 - f) + T[b] * f - T[a:b + 1], axis=1) / (0.0015 * H)
            e = np.nan_to_num(np.maximum(er, et), nan=1e9, posinf=1e9)
            e[0] = e[-1] = 0
            k = int(e.argmax())
            if e[k] > 1:
                garde.add(a + k)
                pile += [(a, a + k), (a + k, b)]
        A.cles[j] = sorted(garde)


def exporter(mod, sq, racine, dire, etape):
    if not sq.anims:
        return
    dossier = os.path.join(racine, "art", "export", "bestiaire", mod.ID)
    os.makedirs(dossier, exist_ok=True)
    H = mod.HAUTEUR
    loin = portees(sq)
    for A in sq.anims.values():
        reduire(A, H, loin)
    # --- JSON
    f = lambda v, n=3: round(float(v), n) + 0.0
    with open(os.path.join(dossier, "animations.json"), "w", encoding="utf-8") as g:
        g.write('{\n "id": "%s",\n "repere": "jeu : X droite, Y haut, avant -Z ; piste = [temps, rx, ry, rz, tx, ty, tz] en degres et studs ; '
                'Motor6D.Transform = CFrame.new(tx, ty, tz) * CFrame.fromOrientation(rx, ry, rz) ; interpolation lineaire (CFrame:Lerp)",\n "animations": {\n' % mod.ID)
        for i, A in enumerate(sq.anims.values()):
            tete = {"duree": A.duree, "boucle": A.boucle, "reperes": A.reperes, "vitesse": round(abs(A.vitesse), 2)}
            g.write(f'  "{A.nom}": {{{json.dumps(tete, ensure_ascii=False)[1:-1]}, "pistes": {{\n')
            g.write(",\n".join('   "%s": %s' % (sq.noms[j], json.dumps([[f(A.temps[k])] + [f(v, 2) for v in euler(A.R[k, j])] + [f(v) for v in A.T[k, j]] for k in ks]))
                               for j, ks in A.cles.items()))
            g.write("\n  }}" + (",\n" if i < len(sq.anims) - 1 else "\n"))
        g.write(" }\n}\n")
    # --- rbxmx
    chemin = os.path.join(dossier, "animations.rbxmx")
    PRIO = {"repos": 0, "marche": 1, "course": 1}
    ref = [0]

    def item(classe, props, enfants):
        ref[0] += 1
        return f'<Item class="{classe}" referent="R{ref[0]}"><Properties>{props}</Properties>{enfants}</Item>'

    def cf(R, T):
        return "".join(f"<{n}>{f(v, 5):g}</{n}>" for n, v in zip(("X", "Y", "Z"), T)) + "".join(
            f"<R{a}{b}>{f(R[a, b], 6):g}</R{a}{b}>" for a in range(3) for b in range(3))

    def pose(A, j, k, tout):
        fils = "".join(p for p in (pose(A, e, k, tout) for e in sq.enfants[j]) if p)
        cle = tout or (j in A.cles and k in A.cles[j])
        if not cle and not fils:
            return ""
        cle = cle and j != 0
        R, T = (A.R[k, j], A.T[k, j]) if cle else (np.eye(3), np.zeros(3))
        return item("Pose", f'<string name="Name">{sq.noms[j]}</string><CoordinateFrame name="CFrame">{cf(R, T)}</CoordinateFrame>'
                            f'<token name="EasingDirection">0</token><token name="EasingStyle">0</token><float name="Weight">{1 if cle else 0}</float>', fils)
    blocs = []
    for A in sq.anims.values():
        n = len(A.temps)
        rep = {}
        for r, t in A.reperes.items():
            rep.setdefault(int(np.abs(A.temps - t).argmin()), []).append(r)
        idx = sorted({0, n - 1} | set(rep) | {k for ks in A.cles.values() for k in ks})
        ims = []
        for k in idx:
            marq = "".join(item("KeyframeMarker", f'<string name="Name">{r}</string><string name="Value"></string>', "") for r in rep.get(k, []))
            ims.append(item("Keyframe", f'<string name="Name">Keyframe</string><float name="Time">{f(A.temps[k], 5):g}</float>', marq + pose(A, 0, k, k in (0, n - 1))))
        blocs.append(item("KeyframeSequence", f'<string name="Name">{A.nom}</string><bool name="Loop">{str(A.boucle).lower()}</bool>'
                                              f'<token name="Priority">{PRIO.get(A.nom, 2)}</token><float name="AuthoredHipHeight">0</float>', "\n".join(ims)))
    with open(chemin, "w", encoding="utf-8") as g:
        g.write('<roblox version="4">\n' + item("Folder", f'<string name="Name">Animations_{mod.ID}</string>', "\n".join(blocs)) + "\n</roblox>\n")
    essai_motor6d(sq, chemin, os.path.join(dossier, "rig.json"), H, dire)
    dire("ok", f"animations : {len(sq.anims)}, {sum(len(k) for A in sq.anims.values() for k in A.cles.values())} clés, rbxmx {os.path.getsize(chemin) // 1024} Ko")
    etape("animations écrites")


def essai_motor6d(sq, chemin, rig, H, dire):
    """Relit animations.rbxmx et rig.json comme le ferait Roblox (monde = parent * C0 * Transform * C1^-1) et compare aux poses du film."""
    # la convention d'abord : rx > 0 lève le museau, ry > 0 tourne vers sa gauche (-X), rz > 0 penche vers sa gauche
    av, ht = np.array([0, 0, -1.0]), np.array([0, 1.0, 0])
    assert (rot(30, 0, 0) @ av)[1] > 0.4 and (rot(0, 30, 0) @ av)[0] < -0.4 and (rot(0, 0, 30) @ ht)[0] < -0.4
    assert np.allclose(rot(*euler(rot(20, -50, 70))), rot(20, -50, 70))
    if os.path.exists(rig):
        d = {a["nom"]: a for a in json.load(open(rig, encoding="utf-8"))["articulations"]}
        if set(d) != set(sq.noms) or max(np.abs(np.array(d[n]["c0"]) - sq.c0[k]).max() for k, n in enumerate(sq.noms) if k) > 2e-3:
            dire("ERREUR", "rig.json ne correspond plus au modèle : relancer --texture ou --tout")
            return
        c0 = {n: np.array(a["c0"]) for n, a in d.items()}
        par = {n: a["parent"] for n, a in d.items()}
    else:
        dire("avis", "rig.json absent : lancer --texture")
        c0, par = {n: sq.c0[k] for k, n in enumerate(sq.noms)}, {n: sq.noms[p] if p >= 0 else None for n, p in zip(sq.noms, sq.par)}
    prop = lambda e, n: next((x for x in e.find("Properties") if x.get("name") == n), None)
    pire, nb = 0.0, 0
    for ks in ET.parse(chemin).getroot().iter("Item"):
        if ks.get("class") != "KeyframeSequence":
            continue
        A = sq.anims[prop(ks, "Name").text]
        pistes = {}

        def lire(e, parent, t):
            n = prop(e, "Name").text
            assert par.get(n) == parent, f"pose {n} rangée sous {parent}"
            if float(prop(e, "Weight").text) > 0:
                c = {x.tag: float(x.text) for x in prop(e, "CFrame")}
                pistes.setdefault(n, []).append((t, quat(np.array([[c[f"R{a}{b}"] for b in range(3)] for a in range(3)])), np.array([c["X"], c["Y"], c["Z"]])))
            for x in e.findall("Item"):
                lire(x, n, t)
        for kf in ks.findall("Item"):
            t = float(prop(kf, "Time").text)
            for x in kf.findall("Item"):
                if x.get("class") == "Pose":
                    lire(x, None, t)
        for i in range(0, len(A.temps), 3):
            t = A.temps[i]
            M = {}
            for n in sq.noms:
                R, T = np.eye(3), np.zeros(3)
                if n in pistes:
                    p = pistes[n]
                    k = max(0, min(len(p) - 2, sum(x[0] <= t + 1e-9 for x in p) - 1))
                    (ta, qa, xa), (tb, qb, xb) = p[k], p[k + 1]
                    u = min(1, max(0, (t - ta) / (tb - ta)))
                    q = qa * (1 - u) + (qb if qa.dot(qb) > 0 else -qb) * u
                    R, T = dequat(q / np.linalg.norm(q)), xa * (1 - u) + xb * u
                if par[n] is None:
                    M[n] = (R, T)
                else:
                    W, X = M[par[n]]
                    M[n] = (W @ R, X + W @ (c0[n] + T))
            for j, X in sq.pts.items():
                n = sq.noms[j]
                e = (X @ M[n][0].T + M[n][1]) - (X @ A.W[i, j].T + A.P[i, j])
                pire = max(pire, np.abs(e).max())
                nb += len(X)
    dire("ok" if pire < 0.012 * H else "ERREUR", f"Motor6D : fichier Roblox relu, {nb} sommets comparés au film, écart maximal {pire:.3f} stud")
    lune = "/tmp/claude-0/s/466780341681/scratchpad/bin/lune"
    if os.path.exists(lune):
        s = os.path.join(os.path.dirname(os.path.abspath(__file__)), "kit_relire.luau")
        r = subprocess.run([lune, "run", s, chemin], capture_output=True, text=True)
        dire("ok" if r.returncode == 0 else "ERREUR", "lecture par lune : " + (r.stdout.strip() or r.stderr.strip())[:300])


# ------------------------------------------------------------------ film
def deformer(sq, S, A, t):
    """Sommets et normales (repère de Blender) à l'instant t, et matrices monde (repère du jeu) des articulations."""
    x = min(max(t / A.duree, 0), 1) * (len(A.temps) - 1)
    i = min(int(x), len(A.temps) - 2)
    f = x - i
    W = A.W[i] * (1 - f) + A.W[i + 1] * f
    P = A.P[i] * (1 - f) + A.P[i + 1] * f
    u, _, v = np.linalg.svd(W)
    W = u @ v
    Wb = np.einsum("ai,kij,jb->kab", B2J.T, W, B2J)
    j = sq.art2j[S.art]
    piv = sq.piv[j] @ B2J
    return np.einsum("tij,tkj->tki", Wb[j], S.P - piv[:, None]) + (P @ B2J)[j][:, None], np.einsum("tij,tkj->tki", Wb[j], S.N), W, P


def _couleurs_vives(mod):
    """Couleurs de MATIERES et d'EFFETS, sans doublon."""
    L = [tuple(int(d["hex"].lstrip("#")[i:i + 2], 16) for i in (0, 2, 4)) for d in mod.MATIERES.values()]
    for e in (getattr(mod, "EFFETS", None) or {}).values():
        L += [tuple(int(x) for x in c["color"]) for c in e.get("layers", []) if c.get("color")]
    return list(dict.fromkeys(L))


def filmer(mod, S, sq, effets, racine, essais, o, dire, etape):
    noms = [n for n in sq.anims if not o.seulement or n in o.seulement.split(",")]
    if not noms:
        return
    lac = getattr(mod, "VUE", (28, 9))
    k = dict(texture=S.texture)
    if S.texture is None:
        k = dict(occ=rendu.Occlusion(S, 32, 160), px=0.05)

    def scene(cote, nom):
        """Un cadre par animation : tout ce que le monstre y balaie."""
        A = sq.anims[nom]
        pts = [S.P.reshape(-1, 3)[::3]] + [deformer(sq, S, A, t)[0].reshape(-1, 3)[::3] for t in np.linspace(0, A.duree, 9)]
        return rendu.cadrer(S, lac[0], lac[1], cote, cote, fov=26, marge=1.02, zone=np.concatenate(pts))
    if o.images:
        n, cote = o.images, o.px or 260
        im = Image.new("RGB", (cote * n, cote * len(noms)))
        for l, nom in enumerate(noms):
            A, cam = sq.anims[nom], scene(cote, nom)
            for c in range(n):
                t = A.duree * c / (n if A.boucle else n - 1)
                P, N, W, Q = deformer(sq, S, A, t)
                a = rendu.dessiner(S, cam, 2, P, N, dessus=effets.pour(A, t, W, Q, sq), **k)
                im.paste(rendu.etiqueter(rendu.image(a), f"{nom} {t:.2f}", 12), (c * cote, l * cote))
        f = os.path.join(essais, "images.png")
        im.save(f)
        etape(f"images : {f}")
        return
    images, ips = [], 15
    for nom in noms:
        A, cam = sq.anims[nom], scene(480, nom)
        nb = max(4, round(A.duree * ips))
        une = []
        for i in range(nb if A.boucle else nb + 1):
            t = A.duree * i / nb
            P, N, W, Q = deformer(sq, S, A, t)
            a = rendu.dessiner(S, cam, 1 if nb > 60 else 2, P, N, dessus=effets.pour(A, t, W, Q, sq), **k)
            une.append(rendu.etiqueter(rendu.image(a), nom, 16))
        images += une * (A.tours if A.boucle else 1) + ([une[-1]] * 6 if not A.boucle else [])
    essai = bool(o.seulement)
    sortie = os.path.join(essais, "film.gif") if essai else os.path.join(racine, "art", "preview", "bestiaire", f"{mod.ID}.gif")
    os.makedirs(os.path.dirname(sortie), exist_ok=True)
    vives = _couleurs_vives(mod)
    for couleurs, saut, cote in ((128, 1, 480), (96, 1, 480), (96, 2, 480), (80, 2, 440), (72, 2, 400), (64, 3, 400), (64, 3, 340)):
        s = images[::saut]
        pal = Image.new("RGB", (240 * 4, 240 * 4 + 120))
        for i in range(16):                                      # seize images réparties sur tout le film
            pal.paste(s[len(s) * i // 16].resize((240, 240)), ((i % 4) * 240, (i // 4) * 240))
        # bande des couleurs du modèle et des effets : sans elle, les petites zones vives (un cœur, une rose) prennent la couleur du voisin
        trait = ImageDraw.Draw(pal)
        for i, c in enumerate(vives):
            for j, k in enumerate((0.55, 0.85, 1.15)):
                trait.rectangle([960 * i // len(vives), 960 + 40 * j, 960 * (i + 1) // len(vives), 999 + 40 * j], fill=tuple(min(250, int(x * k)) for x in c))
        pal = pal.quantize(couleurs, method=Image.Quantize.MEDIANCUT)
        q = [x.resize((cote, cote), Image.LANCZOS).quantize(palette=pal, dither=Image.Dither.NONE) for x in s]
        q[0].save(sortie, save_all=True, append_images=q[1:], duration=round(1000 / ips * saut), loop=0, optimize=False, disposal=1)
        mo = os.path.getsize(sortie) / 1e6
        if mo < 3.9:
            break
    dire("ok" if mo < 4 else "ERREUR", f"film : {sortie} ({len(s)} images, {mo:.1f} Mo)")
    etape("film")
