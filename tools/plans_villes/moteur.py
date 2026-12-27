"""Moteur commun des plans de ville : rues qui suivent la pente, bâtiments uniques, maisons, champs, vues, export.

Une ville est décrite dans tools/plans_villes/villes/<id>.py (une fonction `dessiner()` qui rend une `Ville`).
Repère Roblox : x vers l'est, z vers le sud. `lacet` en degrés, façade vers +z à 0, vers +x à 90 (plan_village.py).
Aucun hasard non fixé : la même graine donne le même plan.
"""
import json
import math
import random

import numpy as np
from scipy import ndimage as ndi
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from shapely.geometry import LineString, MultiPolygon, Point, Polygon, box
from shapely.ops import nearest_points, unary_union
from shapely.prepared import prep

import modeles
from relief import RELEVES, Relief, appliquer, villes

VILLES = villes()
DENIVELE_MAX = 7.5  # le même seuil que plan_village.py
VOISINS = [(1, 0), (0, 1), (1, 1), (-1, 1), (2, 1), (1, 2), (-1, 2), (-2, 1)]


def bruit(rng, forme, echelle):
    n = ndi.gaussian_filter(rng.standard_normal(forme), echelle)
    return n / (n.std() + 1e-9)


def polygone(p):
    return p if isinstance(p, (Polygon, MultiPolygon)) else Polygon(p)


def tache(x, z, rx, rz=None, angle=0, n=14, irr=0.14, graine=1):
    """Contour irrégulier : une clairière, une place, un îlot. Jamais un cercle parfait."""
    r = random.Random(graine)
    rz = rz or rx
    ph = [r.uniform(0, 6.28) for _ in range(3)]
    a0, pts = math.radians(angle), []
    for i in range(n):
        a = 2 * math.pi * i / n
        k = 1 + irr * (math.sin(2 * a + ph[0]) * .6 + math.sin(3 * a + ph[1]) * .5 + math.sin(5 * a + ph[2]) * .25)
        u, v = rx * k * math.cos(a), rz * k * math.sin(a)
        pts.append((round(x + u * math.cos(a0) - v * math.sin(a0)), round(z + u * math.sin(a0) + v * math.cos(a0))))
    return Polygon(pts)


def lisser(pts, sigma=2.2, pas=9.0):
    """Courbe régulière qui garde ses deux bouts."""
    l = LineString(pts)
    if l.length < 3 * pas:
        return [tuple(p) for p in pts]
    n = max(4, int(l.length / pas))
    q = np.array([l.interpolate(i / n, normalized=True).coords[0] for i in range(n + 1)])
    t = np.linspace(0, 1, n + 1)[:, None]
    droite = q[0] + (q[-1] - q[0]) * t
    return [tuple(p) for p in ndi.gaussian_filter1d(q - droite, sigma, axis=0, mode="constant") * 1.0 + droite]


def reporter(axe, hauteurs, vers):
    """Hauteurs données le long de `axe`, relues aux points de `vers` (axe simplifié)."""
    l = LineString(axe)
    s = [l.project(Point(q)) for q in axe]
    return [round(float(np.interp(l.project(Point(q)), s, hauteurs)), 1) for q in vers]


def arrondir(axe, tol=1.0):
    s = LineString(axe).simplify(tol)
    r = [[int(round(x)), int(round(z))] for x, z in s.coords]
    return [p for i, p in enumerate(r) if i == 0 or p != r[i - 1]]


class Ville:
    def __init__(self, ident, nom, graine, releve=None, maille=20, noms_rues=(), flane=.30):
        self.flane, self.arbres = flane, {}
        self.id, self.nom, self.alea = ident, nom, random.Random(graine)
        self.R = Relief(releve or ident)
        self.np_alea = np.random.default_rng(graine)
        self.M = dict(modeles.catalogue())
        self.nouveaux = {}
        self.place = self.nom_place = None
        self.places, self.rues, self.lots, self.formes = {}, {}, [], []
        self.zones, self.points, self.travaux, self.eaux_a_creuser = [], [], [], []
        self.services, self.textes, self.reperes_locaux = {}, {}, []
        self.noms_rues = list(noms_rues)
        self.teintes, self.quartiers = {}, {}
        self.fourchette, self.styles_rues = (0, 9999), {}
        self.infos, self.refus = {}, {}
        self.arrivee = None
        self.perspectives, self.parvis = [], []
        self._cases = {}
        self._graphe(maille)

    # --- modèles ---------------------------------------------------------------------------------------------------
    def proposer(self, nom, *a, **k):
        assert nom not in self.M, f"{nom} existe déjà"
        self.M[nom] = self.nouveaux[nom] = modeles.proposer(nom, *a, **k)

    # --- relief ----------------------------------------------------------------------------------------------------
    def terrasser(self, forme, altitude, raccord=30, raison="", ):
        """Met une forme à plat (altitude fixe) et note le travail pour Studio."""
        p = polygone(forme)
        avant = self._alt(p)
        self._travail({"genre": "plateforme", "forme": [list(map(round, c)) for c in p.exterior.coords[:-1]], "altitude": round(altitude, 1),
                       "raccord": raccord, "avant": [round(v, 1) for v in avant], "raison": raison})

    def _travail(self, t):
        appliquer(self.R, t)
        self.travaux.append(t)

    def _alt(self, p):
        x0, z0, x1, z1 = p.bounds
        X, Z = np.meshgrid(np.arange(x0, x1 + 1, 10), np.arange(z0, z1 + 1, 10))
        pp = prep(p.buffer(1))
        v = [self.R.h(x, z) for x, z in zip(X.ravel(), Z.ravel()) if pp.contains(Point(x, z))]
        return (float(min(v)), float(max(v))) if v else (0.0, 0.0)

    def gradin(self, nom, axe, largeur, altitudes, raccord=26, raison=""):
        """Banquette taillée le long d'une rue : `altitudes` au départ et à l'arrivée."""
        a, b = altitudes
        self._travail({"genre": "gradin", "axe": arrondir(axe), "largeur": largeur, "altitudes": [round(a, 1), round(b, 1)],
                       "raccord": raccord, "raison": raison or f"banquette de « {nom} »"})

    def creuser(self, nom, forme, profondeur, niveau=None, raison=""):
        """Eau à creuser. Les trous du polygone sont des îlots : ils restent à sec."""
        if isinstance(forme, MultiPolygon):
            for q in forme.geoms:
                if q.area > 300:
                    self.creuser(nom, q, profondeur, niveau, raison)
            return
        p = polygone(forme)
        niveau = round(self._alt(p)[0] - .5, 1) if niveau is None else niveau
        self.eaux_a_creuser.append(p)
        self.travaux.append({"genre": "eau_a_creuser", "nom": nom, "forme": [list(map(round, c)) for c in p.exterior.coords[:-1]],
                             **({"trous": [[list(map(round, c)) for c in t.coords[:-1]] for t in p.interiors]} if p.interiors else {}),
                             "niveau_eau": niveau, "profondeur": profondeur, "raison": raison})

    # --- tracé -----------------------------------------------------------------------------------------------------
    def _graphe(self, maille):
        R = self.R
        k = max(1, round(maille / R.pas))
        self.gk, self.gpas = k, k * R.pas
        h = ndi.gaussian_filter(R.H, 1.4 * k)[::k, ::k]
        self.gh = h
        self.gz, self.gx = R.Z[::k], R.X[::k]
        n, m = h.shape
        self.gforme = (n, m)
        self.geau = ndi.maximum_filter(R.eau.astype(np.uint8), size=k + 1)[::k, ::k] > 0
        self.gfantaisie = np.exp(self.flane * bruit(self.np_alea, (n, m), 5))
        a, b, l, dh = [], [], [], []
        idx = np.arange(n * m).reshape(n, m)
        for dj, di in VOISINS:
            i0, i1 = 0, n - di
            j0, j1 = max(0, -dj), m - max(0, dj)
            u, v = idx[i0:i1, j0:j1], idx[i0 + di:i1 + di, j0 + dj:j1 + dj]
            a.append(u.ravel())
            b.append(v.ravel())
            L = self.gpas * math.hypot(di, dj)
            l.append(np.full(u.size, L))
            dh.append(np.abs(h.ravel()[u.ravel()] - h.ravel()[v.ravel()]) / L)
        self.ga, self.gb, self.gl, self.gg = map(np.concatenate, (a, b, l, dh))
        self.gobst = np.zeros((n, m), bool)

    def _noeud(self, x, z):
        j = int(np.clip(round((x - self.gx[0]) / self.gpas), 0, self.gforme[1] - 1))
        i = int(np.clip(round((z - self.gz[0]) / self.gpas), 0, self.gforme[0] - 1))
        return i * self.gforme[1] + j

    def _couts(self, kp, mult=None, pont=40):
        m = self.gfantaisie * np.where(self.geau, pont, 1.0) * np.where(self.gobst, 400.0, 1.0)
        if mult is not None:
            m = m * mult
        m = m.ravel()
        w = self.gl * (1 + kp * (self.gg / .10) ** 2) * (m[self.ga] + m[self.gb]) / 2
        n = m.size
        return coo_matrix((w, (self.ga, self.gb)), shape=(n, n)).tocsr()

    def _chemin(self, pred, fin):
        p, m = [fin], self.gforme[1]
        while pred[p[-1]] >= 0:
            p.append(pred[p[-1]])
        return [(float(self.gx[q % m]), float(self.gz[q // m])) for q in p[::-1]]

    def ajouter_rue(self, nom, axe, largeur, genre="rue", sol="", **k):
        assert nom not in self.rues, nom
        self.rues[nom] = {"largeur": largeur, "axe": [tuple(map(float, p)) for p in axe], "genre": genre, **({"sol": sol} if sol else {}), **k}
        self._voirie = None
        return LineString(axe)

    def rue(self, nom, points, largeur, genre="rue", kp=1.0, libre=False, sigma=2.4, pont=40, **k):
        """Rue entre des points de passage : le chemin le moins pentu entre eux (ou le tracé donné si `libre`)."""
        if self.rues:  # les bouts proches d'une rue ou d'une place s'y accrochent
            points = list(points)
            for i in (0, -1):
                q, d = Point(points[i]), self.voirie.distance(Point(points[i]))
                if 0 < d < 45:
                    lignes = unary_union([LineString(r["axe"]) for k, r in self.rues.items() if not self.en_l_air(k)] + ([self.place.buffer(-4)] if self.place else []) + [q.buffer(-4) for q in self.places.values()])
                    n = nearest_points(lignes, q)[0]
                    points.insert(0 if i == 0 else len(points), (n.x, n.y))
        if libre:
            return self.ajouter_rue(nom, self._eviter(lisser(points, sigma, 7), largeur), largeur, genre, **k)
        g, trace = self._couts(kp, pont=pont), []
        for a, b in zip(points, points[1:]):
            na, nb = self._noeud(*a), self._noeud(*b)
            if na == nb:
                morceau = [a, b]
            else:
                _, pred = dijkstra(g, directed=False, indices=na, return_predecessors=True)
                morceau = self._chemin(pred, nb)
                morceau[0], morceau[-1] = a, b
            trace += morceau if not trace else morceau[1:]
        return self.ajouter_rue(nom, self._eviter(lisser(trace, sigma), largeur), largeur, genre, **k)

    def obstacle(self, forme):
        """Interdit aux rues à venir (bâtiment, bosquet gardé, champ de foire)."""
        pp, (x0, z0, x1, z1) = prep(forme), forme.bounds
        for i in np.nonzero((self.gz >= z0) & (self.gz <= z1))[0]:
            for j in np.nonzero((self.gx >= x0) & (self.gx <= x1))[0]:
                if pp.contains(Point(self.gx[j], self.gz[i])):
                    self.gobst[i, j] = True

    def monter(self, etage):
        """Ville à deux étages (0 : au sol, 1 : dans les arbres). Rues, places et maisons de l'autre étage ne gênent plus."""
        self.etage, self._voirie = etage, None

    def en_l_air(self, nom):
        r = self.rues[nom]
        return r.get("genre") == "passerelle" and r.get("niveau", 0) > 0

    @property
    def voirie(self):
        if getattr(self, "_voirie", None) is None:
            self._bandes = {k: LineString(r["axe"]).buffer(r["largeur"] / 2) for k, r in self.rues.items()}
            e, bas = getattr(self, "etage", None), getattr(self, "places_au_sol", ())
            self._voirie = unary_union([*[b for k, b in self._bandes.items() if not self.en_l_air(k) and (e is None or self.rues[k].get("etage", 0) in (e, 2))],
                                        *([self.place] if self.place and e != 0 else []), *[q for k, q in self.places.items() if e is None or (k in bas) == (e == 0)]])
            self._voirie_p = prep(self._voirie)
        return self._voirie

    def _raster(self, geom):
        """Vrai sur les nœuds du graphe proches de `geom` (rues) ou dedans (formes)."""
        import shapely
        X, Z = np.meshgrid(self.gx, self.gz)
        return shapely.distance(geom, shapely.points(X, Z))

    def tisser(self, forme, maille, largeur, genre="ruelle", kp=1.6, boucles=.6, nombre=60, sol="", pente_max=.55, prefixe="Venelle"):
        """Rues secondaires : tant qu'un coin du quartier est loin de tout, un chemin y mène, au plus doux de la pente."""
        p = polygone(forme)
        dedans = self._raster(p) < 1
        haut = ndi.gaussian_filter(self.R.pente, 2)[::self.gk, ::self.gk]
        bon = dedans & ~self.geau & ~self.gobst & (haut < pente_max)
        faites, n = [], self.gforme[0] * self.gforme[1]
        for _ in range(nombre):
            d = self._raster(self.voirie)
            cible = np.where(bon, d, 0) * (1 + .25 * self.np_alea.random(self.gforme))
            k = int(np.argmax(cible))
            if d.ravel()[k] < maille * .62:
                break
            mult = 1 + 2.2 * np.exp(-(d / (maille * .33)) ** 2)
            g = self._couts(kp, mult)
            dist, pred = dijkstra(g, directed=False, indices=k, return_predecessors=True)
            reseau = (d.ravel() <= self.gpas * .55)
            dr = np.where(reseau, dist, np.inf)
            f1 = int(np.argmin(dr))
            if not np.isfinite(dr[f1]):
                bon.ravel()[k] = False
                continue
            c1 = self._chemin(pred, f1)
            axe = c1[::-1]
            if self.alea.random() < boucles:
                m = self.gforme[1]
                x0, z0 = self.gx[k % m], self.gz[k // m]
                vx, vz = c1[-1][0] - x0, c1[-1][1] - z0
                X, Z = np.meshgrid(self.gx, self.gz)
                oppose = ((X - x0) * vx + (Z - z0) * vz) < -.25 * math.hypot(vx, vz) * np.hypot(X - x0, Z - z0)
                dr2 = np.where(oppose.ravel(), dr, np.inf)
                f2 = int(np.argmin(dr2))
                if np.isfinite(dr2[f2]) and dr2[f2] < 5.0 * maille:
                    axe += self._chemin(pred, f2)[1:]
            # Le bout se colle à l'axe de la rue rejointe.
            axe = self._coller(axe)
            if LineString(axe).length < maille * .45:
                bon.ravel()[k] = False
                continue
            axe = self._eviter(lisser(axe, 2.0), largeur)
            if self._bute(axe, largeur):
                bon.ravel()[k] = False
                continue
            nom = self.noms_rues.pop(0) if self.noms_rues else f"{prefixe} {len(self.rues) + 1}"
            self.ajouter_rue(nom, axe, largeur, genre, sol)
            faites.append(nom)
        return faites

    def _eviter(self, axe, largeur):
        """Écarte la courbe des bâtiments déjà posés, sans toucher à ses deux bouts."""
        l = LineString(axe)
        murs = [self.formes[k].buffer(largeur / 2 + 2.5) for k in self._voisins(l, largeur) if not self.lots[k].get("sur_rue") and not self.lots[k].get("niveau")]
        murs = [m for m in murs if m.intersects(l)]
        if not murs:
            return axe
        m = unary_union(murs)
        q = np.array(axe, float)
        for _ in range(8):
            dedans = [i for i in range(1, len(q) - 1) if m.contains(Point(q[i]))]
            for i in dedans:
                b = nearest_points(m.boundary, Point(q[i]))[0]
                q[i] = (b.x, b.y)
            if not dedans:
                break
            lisse = ndi.gaussian_filter1d(q, .8, axis=0, mode="nearest")
            q[1:-1] = lisse[1:-1]
        for i in [i for i in range(1, len(q) - 1) if m.contains(Point(q[i]))]:
            b = nearest_points(m.boundary, Point(q[i]))[0]
            q[i] = (b.x, b.y)
        return [tuple(v) for v in q]

    def _bute(self, axe, largeur):
        b = LineString(axe).buffer(largeur / 2 - .3)
        if any(self.en_l_air(k) and b.intersects(LineString(r["axe"]).buffer(r["largeur"] / 2 + 1)) for k, r in self.rues.items()):
            return True
        return any(self.formes[k].intersects(b) for k in self._voisins(b) if not self.lots[k].get("sur_rue") and not self.lots[k].get("niveau"))

    def elaguer(self, noms):
        """Retire les sentes où personne n'habite, si rien n'en dépend."""
        habitees = {l.get("rue") for l in self.lots}
        for n in [n for n in noms if n not in habitees]:
            avant = len(getattr(self.voirie.buffer(1), "geoms", [0]))
            r = self.rues.pop(n)
            self._voirie = None
            if len(getattr(self.voirie.buffer(1), "geoms", [0])) > avant:
                self.rues[n], self._voirie = r, None

    def _coller(self, axe):
        lignes = unary_union([LineString(r["axe"]) for k, r in self.rues.items() if not self.en_l_air(k)])
        axe = list(axe)
        places = unary_union([self.place, *self.places.values()]).buffer(-4)
        for i, borne in ((0, axe[0]), (-1, axe[-1])):
            q = nearest_points(lignes, Point(borne))[0]
            if q.distance(Point(borne)) < self.gpas * 1.6:
                axe[i] = (q.x, q.y)
            elif not places.is_empty and places.distance(Point(borne)) < self.gpas * 2.2:
                q = nearest_points(places, Point(borne))[0]
                axe.insert(0, (q.x, q.y)) if i == 0 else axe.append((q.x, q.y))
        return axe

    def places_en_plus(self, nom, forme):
        self.places[nom] = polygone(forme)
        self._voirie = None

    def definir_place(self, nom, forme):
        self.nom_place, self.place = nom, polygone(forme)
        self._voirie = None

    # --- bâtiments -------------------------------------------------------------------------------------------------
    def forme(self, nom, x, z, lacet, marge=0.0):
        return Polygon(self.M[nom].coins(x, z, lacet, marge))

    def _voisins(self, p, marge=0.0):
        x0, z0, x1, z1 = p.bounds
        vus = set()
        for i in range(int((x0 - marge) // 80), int((x1 + marge) // 80) + 1):
            for j in range(int((z0 - marge) // 80), int((z1 + marge) // 80) + 1):
                vus |= self._cases.get((i, j), set())
        return vus

    def _inscrire(self, k, p):
        x0, z0, x1, z1 = p.bounds
        for i in range(int(x0 // 80), int(x1 // 80) + 1):
            for j in range(int(z0 // 80), int(z1 // 80) + 1):
                self._cases.setdefault((i, j), set()).add(k)

    def sol(self, nom, x, z, lacet):
        m = self.M[nom]
        nx, nz = max(2, int(m.largeur / 9) + 1), max(2, int(m.profondeur / 9) + 1)
        a, b = np.meshgrid(np.linspace(m.x0, m.x1, nx), np.linspace(m.z0, m.z1, nz))
        t = math.radians(lacet)
        v = self.R.h(x + a * math.cos(t) + b * math.sin(t), z - a * math.sin(t) + b * math.cos(t))
        return float(v.min()), float(v.max())

    def _non(self, raison, valeur=0.0):
        n, m = self.refus.get(raison, (0, 1e9))
        self.refus[raison] = (n + 1, min(m, valeur))

    def libre(self, nom, x, z, lacet, marge=2.5, denivele=DENIVELE_MAX, eau=False, voirie=True, forme=None, niveau=0):
        p = self.forme(nom, x, z, lacet)
        if voirie and (self.voirie, self._voirie_p.intersects(p.buffer(-.4)))[1]:
            return self._non("rue")
        if any(self.en_l_air(k) and self._bandes[k].buffer(3).intersects(p) for k in self.rues):
            return self._non("passerelle")
        q = p.buffer(marge, join_style="mitre") if marge else p.buffer(-.3)
        for k in self._voisins(q):
            if self.lots[k].get("etage", 9) != 9 and getattr(self, "etage", None) == 1 and self.lots[k]["etage"] == 0:
                continue
            if abs(self.lots[k].get("niveau", 0) - niveau) < 30 and self.formes[k].intersects(q):
                return self._non(self.lots[k]["nom"])
        if forme is not None and not forme.contains(Point(x, z)):
            return self._non("hors zone")
        if any(z_["ferme"] and z_["_p"].intersects(p) for z_ in self.zones):
            return self._non("zone fermée")
        if any(c.intersects(p) for c in self.parvis):
            return self._non("parvis")
        if not (eau and niveau == 0 and self.M[nom].h < 34) and any(c["_p"].intersects(p) for c in self.perspectives):
            return self._non("perspective à garder libre")
        m = self.M[nom]
        bas, haut = self.sol(nom, x, z, lacet)
        if haut - bas > denivele:
            return self._non("pente", haut - bas)
        if not eau:
            pts = np.array(m.coins(x, z, lacet, 3) + [(x, z)])
            if self.R.mouille(pts[:, 0], pts[:, 1]).any() or any(e.intersects(p) for e in self.eaux_a_creuser):
                return self._non("eau")
        return p, bas, haut

    def poser(self, nom, x, z, lacet, p, bas, haut, **k):
        x, z = round(x, 1), round(z, 1)
        lot = {"nom": nom, "x": x, "z": z, "lacet": int(round((lacet + 180) % 360 - 180)), "sol": round((bas + haut) / 2, 1),
               "denivele": round(haut - bas, 1), **{a: b for a, b in k.items() if b not in (None, "")}}
        if getattr(self, "etage", None) is not None and "etage" not in lot:
            lot["etage"] = self.etage
        if self.M[nom].avant == "-z":
            lot["avant_modele"] = "-z"
        self.lots.append(lot)
        self.formes.append(self.forme(nom, x, z, lot["lacet"]))
        self._inscrire(len(self.lots) - 1, self.formes[-1])
        return lot

    def perspective(self, vers, x, z, depuis=None, longueur=230, largeur=30, evase=.12):
        """Couloir sans bâtiment, pour qu'un repère lointain se voie de la place."""
        ax, az = depuis or self.place.centroid.coords[0]
        L = math.hypot(x - ax, z - az)
        ux, uz = (x - ax) / L, (z - az) / L
        a, b = largeur / 2, largeur / 2 + evase * longueur
        bx, bz = ax + ux * longueur, az + uz * longueur
        p = Polygon([(ax - uz * a, az + ux * a), (bx - uz * b, bz + ux * b), (bx + uz * b, bz - ux * b), (ax + uz * a, az - ux * a)])
        self.perspectives.append({"vers": vers, "_p": p})

    def unique(self, nom, x, z, vers="rue", raison="", service=None, recherche=70, retrait=3, marge=5, denivele=DENIVELE_MAX, eau=False,
               sur_rue=False, bloque=True, assise=0, **k):
        """Bâtiment placé à la main. `vers` : un lacet, un point regardé, « rue » ou « place ». Cherche tout près si c'est pris.
        `assise` : dénivelé accepté si l'on taille une plateforme sous le bâtiment (notée dans les travaux de relief)."""
        m, self.refus = self.M[nom], {}
        meilleur = None
        rayons = [(0, 0)] if recherche == 0 else [(r * math.cos(a), r * math.sin(a)) for r in range(0, int(recherche) + 1, 5)
                                                   for a in ([0] if r == 0 else np.linspace(0, 2 * math.pi, 8 + r // 5, endpoint=False))]
        for dx, dz in rayons:
            px, pz = x + dx, z + dz
            if vers == "rue":
                q = nearest_points(self.voirie, Point(px, pz))[0]
                cible = (q.x, q.y)
                if Point(px, pz).distance(q) < 1:
                    continue
            elif vers == "place":
                q = nearest_points(self.place, Point(px, pz))[0]
                cible = (q.x, q.y)
            else:
                cible = vers
            lacet = float(vers) if isinstance(vers, (int, float)) else math.degrees(math.atan2(cible[0] - px, cible[1] - pz))
            if vers in ("rue", "place"):  # se rapproche ou s'écarte pour garder le retrait voulu
                d = math.hypot(cible[0] - px, cible[1] - pz)
                u = ((cible[0] - px) / d, (cible[1] - pz) / d) if d > .1 else (0, 1)
                e = d - (m.z1 + retrait)
                px, pz = px + u[0] * e, pz + u[1] * e
            r = self.libre(nom, px, pz, round(lacet), marge, max(denivele, assise), eau, not sur_rue, niveau=k.get("niveau", 0))
            if r:
                meilleur = (px, pz, round(lacet), r)
                break
        if not meilleur:
            raise ValueError(f"{self.id} : pas de place pour {nom} près de ({x}, {z}) : {self.refus}")
        px, pz, lacet, r = meilleur
        if r[2] - r[1] > denivele:
            self.terrasser(self.forme(nom, px, pz, lacet, 5), r[1] + (r[2] - r[1]) * .45, 26, f"Assise de {k.get('titre') or nom}.")
            r = (r[0], *self.sol(nom, px, pz, lacet))
        lot = self.poser(nom, px, pz, lacet, *r, raison=raison, service=service, unique=True, eau=eau or None, sur_rue=sur_rue or None, **k)
        if service:
            self.services.setdefault(service, []).append(len(self.lots) - 1)
        g = self.M[nom]
        w = min(g.largeur * .3, 14)  # le devant de la porte reste libre
        self.parvis.append(Polygon([g.monde(lot["x"], lot["z"], lot["lacet"], (g.porte[0] + a, g.z1 + b)) for a, b in ((-w, 0), (w, 0), (w, 16), (-w, 16))]))
        if bloque and not sur_rue:
            self.obstacle(self.formes[-1].buffer(8))
        return lot

    def border(self, rues, palette, retrait=(2, 7), ecart=(4, 14), tourne=6, forme=None, marge=2.5, doublon=130, denivele=DENIVELE_MAX, cotes=(-1, 1),
               saut=0.0, debut=8, limite=9999, eau=False, quartier=None, rang=False, niveau=0, essais=5, pilotis=None):
        """Maisons le long des rues, façade vers la rue. `palette` : {modèle: poids}. `rang` : façades jointives."""
        forme = polygone(forme) if forme is not None else None
        fp = prep(forme) if forme is not None else None
        noms, poids, posees = list(palette), palette, 0
        compte = {n: sum(1 for l in self.lots if l["nom"] == n) for n in noms}
        for rue in rues:
            r = self.rues[rue]
            ligne, demi = LineString(r["axe"]), r["largeur"] / 2
            for cote in cotes:
                d = debut + self.alea.uniform(0, 6)
                while d < ligne.length - 4 and posees < limite:
                    if saut and self.alea.random() < saut:
                        d += self.alea.uniform(18, 45)
                        continue
                    ordre = sorted(noms, key=lambda n: (compte[n] + 1) / poids[n] * self.alea.uniform(.75, 1.35))[:essais + 3]
                    fait = False
                    for nom in ordre[:essais]:
                        m = self.M[nom]
                        w = m.largeur
                        if d + w > ligne.length + 6:
                            continue
                        a, b = ligne.interpolate(d), ligne.interpolate(d + w)
                        lx, lz = b.x - a.x, b.y - a.y
                        L = math.hypot(lx, lz)
                        if L < .6 * w:
                            continue
                        tx, tz = lx / L, lz / L
                        nx, nz = -tz * cote, tx * cote
                        mx, mz = (a.x + b.x) / 2, (a.y + b.y) / 2
                        bosse = max((ligne.interpolate(d + w * f).x - mx) * nx + (ligne.interpolate(d + w * f).y - mz) * nz for f in (.25, .5, .75))
                        rec = max(bosse, 0) + demi + (0.2 if rang else self.alea.uniform(*retrait)) + m.z1
                        lacet = math.degrees(math.atan2(-nx, -nz)) + (0 if rang else self.alea.uniform(-tourne, tourne))
                        t = math.radians(lacet)
                        cx = (m.x0 + m.x1) / 2
                        x, z = mx + nx * rec - math.cos(t) * cx, mz + nz * rec + math.sin(t) * cx
                        if fp is not None and not fp.contains(Point(x, z)):
                            continue
                        if any(math.hypot(l["x"] - x, l["z"] - z) < doublon for l in self._memes(nom)):
                            continue
                        ok = self.libre(nom, x, z, lacet, -.3 if rang else marge, denivele, eau, True, niveau=niveau)
                        if not ok:
                            continue
                        lot = self.poser(nom, x, z, lacet, *ok, rue=rue, quartier=quartier, niveau=niveau or None)
                        if pilotis is not None:  # plancher au-dessus de l'eau, quel que soit le fond
                            lot.update(sol=pilotis, denivele=0, sur_pilotis=True, eau=True)
                        self._teinter(lot)
                        self._doubles.setdefault(nom, []).append(lot)
                        compte[nom] += 1
                        posees += 1
                        d += w + (0.0 if rang else self.alea.uniform(*ecart))
                        fait = True
                        break
                    if not fait:
                        d += 5 if not rang else 3
        return posees

    _doubles_init = None

    @property
    def _doubles(self):
        if self._doubles_init is None:
            self._doubles_init = {}
        return self._doubles_init

    def _memes(self, nom):
        return self._doubles.get(nom, ())

    def _teinter(self, lot):
        t = {}
        for piece, couleurs in self.teintes.items():
            t[piece] = couleurs[self.alea.randrange(len(couleurs))]
        if t:
            lot["teintes"] = t

    def couronner(self, nom, palette, retrait=(3, 10), **k):
        """Maisons en couronne autour d'une clairière ou d'une petite place, façade vers son centre."""
        p = self.place if nom == self.nom_place else self.places[nom]
        # Le contour tourne dans un sens connu : la maison se met toujours dehors.
        from shapely.geometry.polygon import orient
        self.rues["_tour"] = {"largeur": 0, "axe": list(orient(p, 1.0).exterior.coords)}
        n = self.border(["_tour"], palette, retrait=retrait, cotes=(-1,), quartier=k.pop("quartier", nom), **k)
        del self.rues["_tour"]
        for l in self.lots[-n:] if n else []:
            l["rue"] = nom
        return n

    def cours(self, noms, forme, rayon, largeur=6, ecart=105, libre=24, sol="", genre="ruelle", recul=0):
        """Petites cours au milieu des îlots, reliées par une impasse : la maison donne sur l'eau, pas sur la rue."""
        import shapely
        p = polygone(forme)
        x0, z0, x1, z1 = p.bounds
        X, Z = (a.ravel() for a in np.meshgrid(np.arange(x0, x1, 7), np.arange(z0, z1, 7)))
        pts = shapely.points(X, Z)
        d = shapely.distance(self.voirie, pts)
        murs = shapely.distance(unary_union(self.formes + [c["_p"] for c in self.perspectives]), pts)
        bon = shapely.contains(p.buffer(-rayon - libre), pts) & (murs > rayon + 6) & ~self.R.mouille(X, Z)
        faites = []
        note = np.where(bon, d, 0)
        if recul:  # au plus près de la rue permis, pour laisser la place d'une rangée devant
            note = np.where(bon & (d >= recul), 1e4 - abs(d - recul) - 40 * self.np_alea.random(d.shape), 0)
        for k in np.argsort(-note):
            if len(faites) == len(noms) or not bon[k] or d[k] < max(rayon + 13, recul):
                break
            if any(math.hypot(X[k] - a, Z[k] - b) < ecart for a, b in faites):
                continue
            nom, c = noms[len(faites)], Point(X[k], Z[k])
            q = nearest_points(self.voirie, c)[0]
            axe = [(q.x, q.y), (c.x, c.y)]
            if self._bute(axe, largeur):
                continue
            L = c.distance(q)
            q = Point(q.x - (c.x - q.x) / L * 3, q.y - (c.y - q.y) / L * 3)
            self.ajouter_rue("Passage " + nom[5:] if nom.startswith("Cour ") else "Passage, " + nom, [(q.x, q.y), (c.x, c.y)], largeur, genre, sol)
            self.places_en_plus(nom, tache(c.x, c.y, rayon, rayon * self.alea.uniform(.78, .95), self.alea.randrange(0, 180, 15), n=14, irr=.06, graine=len(faites) + 3))
            faites.append((c.x, c.y))
        return noms[:len(faites)]

    def combler(self, forme, genre, note, retrait=6, mini=260):
        """Ce qui reste vide entre les maisons devient un clos : aucun terrain vague dans une ville serrée."""
        reste = polygone(forme).difference(unary_union([self.voirie.buffer(2.5)] + [f.buffer(2) for f in self.formes] + [q.buffer(3) for q in self.parvis] + [c["_p"] for c in self.perspectives]))
        reste = reste.buffer(-retrait).buffer(retrait - .8)
        n = 0
        for g in getattr(reste, "geoms", [reste]):
            if g.area > mini:
                self.zone("", genre, Polygon(g.exterior).simplify(1), ferme=True, note=note)
                n += 1
        return n

    def assortiment(self, palette, combien, vedettes=(), graine=0):
        """Sous-ensemble de la palette, propre à un quartier : on ne revoit pas deux fois le même groupe de maisons."""
        r = random.Random(f"{self.id}{graine}")
        reste = [n for n in palette if n not in vedettes]
        r.shuffle(reste)
        self.ensembles = getattr(self, "ensembles", set())
        for _ in range(60):
            choix = frozenset(vedettes) | frozenset(reste[:max(0, combien - len(vedettes))])
            if choix not in self.ensembles:
                break
            r.shuffle(reste)
        self.ensembles.add(choix)
        return {n: palette[n] * (2.4 if n in vedettes else r.uniform(.6, 1.4)) for n in palette if n in choix}

    # --- alentours -------------------------------------------------------------------------------------------------
    def zone(self, nom, genre, forme, ferme=False, note=""):
        p = polygone(forme)
        self.zones.append({"nom": nom, "genre": genre, "_p": p, "ferme": ferme, "note": note})
        return p

    def semer(self, forme, especes, pas=26, tronc=9, hors=(), dans=None):
        """Arbres un par un (x, z, lacet, échelle), jamais dans une vue à garder ni devant une porte. `especes` : {modèle: poids}."""
        import shapely
        p = polygone(forme)
        interdit = [self.voirie.buffer(tronc * .6)] + [f.buffer(tronc * .75) for f in self.formes] + [c["_p"].buffer(tronc) for c in self.perspectives] + list(self.parvis)
        interdit += [z["_p"].buffer(4) for z in self.zones if z["genre"] not in ("arbre_geant", "bosquet")] + [polygone(h) for h in hors]
        non = unary_union([q.buffer(0) for q in interdit])
        shapely.prepare(non), shapely.prepare(p)
        x0, z0, x1, z1 = p.bounds
        n = int((x1 - x0) * (z1 - z0) / pas ** 2 * 14)
        X, Z = self.np_alea.uniform(x0, x1, n), self.np_alea.uniform(z0, z1, n)
        pts = shapely.points(X, Z)
        bon = shapely.contains(p, pts) & ~shapely.intersects(non, pts) & ~self.R.mouille(X, Z)
        cases = {}
        for a in (q for l in self.arbres.values() for q in l):
            cases.setdefault((int(a[0] // pas), int(a[1] // pas)), []).append(a)
        noms, poids, faits = list(especes), list(especes.values()), 0
        for x, z in zip(X[bon], Z[bon]):
            c = int(x // pas), int(z // pas)
            if any(math.hypot(a[0] - x, a[1] - z) < pas for i in (-1, 0, 1) for j in (-1, 0, 1) for a in cases.get((c[0] + i, c[1] + j), ())):
                continue
            a = [round(float(x), 1), round(float(z), 1), self.alea.randrange(0, 360, 5), round(self.alea.uniform(.85, 1.2), 2)]
            cases.setdefault(c, []).append(a)
            self.arbres.setdefault(self.alea.choices(noms, poids)[0], []).append(a)
            faits += 1
        return faits

    def parcelles(self, nom, forme, cultures, largeur=34, longueur=130, angle=None, marge=9, mini=700):
        """Champs en lanières, dans le sens de la pente douce, coupés par les rues et les maisons."""
        p = polygone(forme)
        c = p.representative_point()
        if angle is None:
            i, j, _, _ = self.R._case(c.x, c.y)
            s = np.s_[max(0, i - 12):i + 13, max(0, j - 12):j + 13]
            angle = math.degrees(math.atan2(self.R.gz[s].mean(), self.R.gx[s].mean())) + 90
        reste = p.difference(self.voirie.buffer(marge)).difference(unary_union([f.buffer(marge) for f in self.formes]))
        reste = reste.difference(unary_union(self.parvis + [z["_p"].buffer(4) for z in self.zones] + [e.buffer(12) for e in self.eaux_a_creuser]))
        from shapely.affinity import rotate
        x0, z0, x1, z1 = rotate(p, -angle, origin=c).bounds
        n, v = 0, z0
        while v < z1:
            w = largeur * self.alea.uniform(.75, 1.3)
            u = x0 - self.alea.uniform(0, longueur)
            while u < x1:
                L = longueur * self.alea.uniform(.7, 1.3)
                b = rotate(box(u + 2, v + 2, u + L - 2, v + w - 2), angle, origin=c).intersection(reste)
                b = max(getattr(b, "geoms", [b]), key=lambda g: g.area)
                if b.geom_type == "Polygon" and b.area > mini and b.area > .45 * w * L and not self._eau_dans(b):
                    self.zones.append({"nom": nom, "genre": self.alea.choice(cultures), "_p": b.simplify(1.5), "ferme": False, "note": ""})
                    n += 1
                u += L
            v += w
        return n

    def _eau_dans(self, p):
        q = p.representative_point()
        pts = np.array(list(p.exterior.coords) + [(q.x, q.y)])
        return bool(self.R.mouille(pts[:, 0], pts[:, 1]).any())

    def point(self, genre, x, z, nom="", role="", quand=""):
        self.points.append({k: v for k, v in dict(genre=genre, nom=nom, x=round(x, 1), z=round(z, 1), role=role, quand=quand).items() if v != ""})

    def devant(self, ref, d=7, cote=0):
        """Point devant la porte d'un bâtiment posé (nom de modèle ou titre)."""
        l = next(q for q in self.lots if ref in (q["nom"], q.get("titre")))
        m = self.M[l["nom"]]
        x, z = m.monde(l["x"], l["z"], l["lacet"], (m.porte[0] + cote, m.z1 + d))
        return round(x, 1), round(z, 1)

    def raccord(self, ref, i=0):
        """Bout de terrasse où se branche une passerelle (`raccords` du manifeste), en coordonnées du monde."""
        l = next(q for q in self.lots if q["nom"] == ref)
        m = self.M[ref]
        x, _, z = m.raccords[i]
        return m.monde(l["x"], l["z"], l["lacet"], (x, z))

    def pnj(self, ref, nom, role="", quand="", d=7, cote=0):
        x, z = ref if isinstance(ref, tuple) else self.devant(ref, d, cote)
        self.point("pnj", x, z, nom, role, quand)

    def histoire(self, ref, nom, role="", d=12, cote=-6):
        x, z = ref if isinstance(ref, tuple) else self.devant(ref, d, cote)
        self.point("histoire", x, z, nom, role)

    def repere_local(self, ref, nom=None, hauteur=None):
        l = next(q for q in self.lots if ref in (q["nom"], q.get("titre")))
        self.reperes_locaux.append({"nom": nom or l.get("titre") or ref, "x": l["x"], "z": l["z"], "hauteur": hauteur or round(self.M[l["nom"]].h * .95)})

    def eclairer(self, rues, pas=85, ecart=2.0):
        """Lanternes de rue, en quinconce, hors de la chaussée et des murs."""
        for rue in rues:
            r = self.rues[rue]
            l, cote, d = LineString(r["axe"]), 1, pas * .4
            while d < l.length:
                a, b = l.interpolate(max(0, d - 2)), l.interpolate(min(l.length, d + 2))
                L = math.hypot(b.x - a.x, b.y - a.y) or 1
                k = (r["largeur"] / 2 + ecart) * cote
                p = Point((a.x + b.x) / 2 - (b.y - a.y) / L * k, (a.y + b.y) / 2 + (b.x - a.x) / L * k)
                if not any(self.formes[i].distance(p) < 1 for i in self._voisins(p.buffer(4))):
                    self.point("lumiere", p.x, p.y, "lanterne_rue")
                cote, d = -cote, d + pas

    # --- export ----------------------------------------------------------------------------------------------------
    def profil(self, axe):
        """Altitudes adoucies le long d'une rue (studs)."""
        a = np.array(axe, float)
        h = np.atleast_1d(self.R.h(a[:, 0], a[:, 1]))
        l = LineString(axe)
        n = max(2, int(l.length / 10))
        s = np.array([l.interpolate(i / n, normalized=True).coords[0] for i in range(n + 1)])
        v = ndi.gaussian_filter1d(np.atleast_1d(self.R.h(s[:, 0], s[:, 1])), 2.2, mode="nearest")
        return [round(float(np.interp(l.project(Point(p)), np.linspace(0, l.length, n + 1), v)), 1) for p in axe] if len(h) else []

    def donnees(self):
        c = VILLES[self.id.split("/")[0]]
        cx, cz = c["x"], c["z"]
        rues = {}
        for k, r in self.rues.items():
            axe = arrondir(r["axe"])
            rues[k] = {"largeur": r["largeur"], "axe": axe, "genre": r["genre"], "axe_rel": [[x - cx, z - cz] for x, z in axe], "profil": reporter(r["axe"], r["hauteurs"], axe) if r.get("hauteurs") else self.profil(axe),
                       **{a: b for a, b in r.items() if a in ("sol", "pont", "niveau", "exterieure", "libre", "etage")}}
        lots = []
        for i, l in enumerate(self.lots, 1):
            m = self.M[l["nom"]]
            lots.append({"n": i, "nom": l["nom"], "x": l["x"], "z": l["z"], "rx": round(l["x"] - cx, 1), "rz": round(l["z"] - cz, 1),
                         **{a: b for a, b in l.items() if a not in ("nom", "x", "z")}, "modele_etat": m.etat, **({"visitable": True} if l.get("ouverte") or m.visitable else {})})
        return {
            "etat": "PROPOSITION d'Atelier, rien n'est posé",
            "repere": "Roblox, studs ; lacet en degrés, façade vers +z à 0, vers +x à 90 ; avant_modele « -z » : ajouter 180 au lacet",
            "centre": {"x": cx, "z": cz, "altitude": round(float(self.R.h(cx, cz)), 1),
                       "note": "rx, rz, axe_rel : par rapport à ce centre ; le reste est en coordonnées du monde. Relief figé le 27/12, docs/refonte/RELIEF_VILLES.md"},
            "ville": self.id, "nom": self.nom,
            "place": [list(map(round, c)) for c in self.place.exterior.coords[:-1]], "nom_place": self.nom_place,
            "places": {k: [list(map(round, c)) for c in p.exterior.coords[:-1]] for k, p in self.places.items()},
            "arrivee": self.arrivee, "fourchette_maisons": list(self.fourchette),
            "rues": rues, "lots": lots,
            "services": {k: [i + 1 for i in v] for k, v in self.services.items()},
            "arbres": {n: l for n, l in sorted(self.arbres.items())},
            "zones": [{"nom": z["nom"], "genre": z["genre"], "forme": [list(map(round, c)) for c in z["_p"].exterior.coords[:-1]],
                       **({"note": z["note"]} if z["note"] else {})} for z in self.zones],
            "points": [{**q, "rx": round(q["x"] - cx, 1), "rz": round(q["z"] - cz, 1)} for q in self.points], "relief": self.travaux, "reperes_locaux": self.reperes_locaux,
            "modeles_a_faire": {n: {"largeur": m.largeur, "profondeur": m.profondeur, "hauteur": m.h, "role": m.fiche[0], "description": m.fiche[1],
                                    "priorite": m.fiche[2], "porte": list(m.porte), **({"ronde": True} if m.contour else {})} for n, m in self.nouveaux.items()},
            "perspectives": [{"vers": c["vers"], "forme": [list(map(round, q)) for q in c["_p"].exterior.coords[:-1]]} for c in self.perspectives],
            "textes": self.textes,
            **self.infos,
        }


def ecrire(chemin, d):
    """JSON lisible, une ligne par lot, par rue et par point (les diffs restent courts)."""
    def court(v):
        return json.dumps(v, ensure_ascii=False)
    l = ["{"]
    cles = list(d)
    for i, k in enumerate(cles):
        v, fin = d[k], "," if i < len(cles) - 1 else ""
        if isinstance(v, list) and v and isinstance(v[0], dict):
            l.append(f' "{k}": [')
            l += [f"  {court(x)}{',' if j < len(v) - 1 else ''}" for j, x in enumerate(v)]
            l.append(f" ]{fin}")
        elif isinstance(v, dict) and v and k in ("rues", "places", "modeles_a_faire", "services"):
            l.append(f' "{k}": {{')
            l += [f"  {court(a)}: {court(b)}{',' if j < len(v) - 1 else ''}" for j, (a, b) in enumerate(v.items())]
            l.append(f" }}{fin}")
        else:
            l.append(f' "{k}": {court(v)}{fin}')
    l.append("}")
    chemin.write_text("\n".join(l) + "\n", encoding="utf-8", newline="")


def routes_studio():
    return json.loads((RELEVES / "routes.json").read_text(encoding="utf-8"))


def troncon(nom, depuis, longueur, saut=0.0, sens=1):
    """Morceau d'une route de Studio, à partir du point le plus proche de `depuis`, sur `longueur` studs dans un sens."""
    from shapely.ops import substring
    l = min((LineString(m) for m in routes_studio()[nom]["morceaux"] if len(m) > 1), key=lambda m: (round(m.distance(Point(depuis))), -m.length))
    s = l.project(Point(depuis))
    a, b = s + sens * saut, s + sens * (saut + longueur)
    c = substring(l, max(0, min(a, b)), min(l.length, max(a, b)))
    return list(c.coords) if sens > 0 else list(c.coords)[::-1]
