"""Kit du bestiaire, 1/6 : la sculpture. `SculptureKit` étend `sculpture_b.Sculpture` sans la modifier (pas de limite de pièces ni de triangles,
articulations en plus) et retient, pour chaque coin de face, sa place le long de la pièce : c'est ce qui permet de peindre un fil de bois,
une nervure de feuille ou un rang d'écailles dans le bon sens, sans couture.

`Soupe` : tous les triangles du monstre en tableaux numpy (repère de Blender : avant -Y, haut +Z, gauche du monstre +X, en studs)."""
import contextlib
import math

import bmesh
import numpy as np
from mathutils import Vector as V

import noyau
from sculpture_b import Sculpture


def hex_rgb(h):
    h = h.lstrip("#")
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


class SculptureKit(Sculpture):
    """`m` reçu par `modele(m)` : le vocabulaire de `Sculpture` à l'identique, seul le dépôt des faces change."""

    _ligne = None
    _local = None

    @contextlib.contextmanager
    def rayonnant(self, centre, axe=(0, 0, 1), rayon=1.0):
        """Volumes ronds posés à la main (chapeau, bouclier, fleur) : le motif rayonne du centre vers le bord (t = 0 au centre, 1 au bord)."""
        c, a = V(centre), V(axe).normalized()
        x = a.orthogonal().normalized()
        y = a.cross(x)

        def local(p):
            d = p - c
            u, v = d.dot(x), d.dot(y)
            r = math.hypot(u, v)
            k = 1.1 * rayon / max(r, 1e-6) * min(1.0, r / (0.15 * rayon))
            return V((u * k, v * k, r)), V((min(1.0, r / rayon), 0.5, rayon))
        self._local, self._memo = local, {}
        try:
            yield self
        finally:
            self._local = None

    def _bm(self, role):
        if self._temp is None and (self._art, role) not in self.groupes:
            assert role in self.roles, f"{self.id} : rôle de couleur inconnu « {role} » (à déclarer dans MATIERES)"
            bm = bmesh.new()
            bm.faces.layers.int.new("serie")
            bm.loops.layers.float_vector.new("q")
            bm.loops.layers.float_vector.new("u")
            self.groupes[(self._art, role)] = bm
        return super()._bm(role)

    # place d'un point le long de la ligne du loft en cours : (côté, haut, abscisse), (t, côté relatif, longueur), demi-largeur
    def _place(self, p):
        C, F, S, larg = self._ligne
        meilleur = None
        for i in range(len(C) - 1):
            a, d = C[i], C[i + 1] - C[i]
            l2 = d.length_squared
            if l2 < 1e-12:
                continue
            f = (p - a).dot(d) / l2
            f = max(0.0, min(1.0, f))
            e = (p - (a + d * f)).length
            if meilleur is None or e < meilleur[0] - 1e-6:
                meilleur = (e, i, f)
        if meilleur is None:
            return None
        _, i, f = meilleur
        o = C[i].lerp(C[i + 1], f)
        s = F[i][0].lerp(F[i + 1][0], f)
        u = F[i][1].lerp(F[i + 1][1], f)
        d = p - o
        L = S[-1] or 1.0
        x = d.dot(s)
        l = larg[i] + (larg[i + 1] - larg[i]) * f
        lmax = max(larg) or 1.0
        ab = S[i] + (S[i + 1] - S[i]) * f
        # au-delà des bouts (calottes) : on prolonge l'abscisse
        t = (C[i + 1] - C[i]).normalized()
        ab += d.dot(t) if f in (0.0, 1.0) else 0.0
        return V((x, d.dot(u), ab)), V((max(0.0, min(1.0, ab / L)), x / max(l, 0.12 * lmax), lmax))

    def loft(self, sections, peintre="corps", *a, **k):
        S = [(V(s[0]), s[1]) for s in sections]
        nb = len(S)
        cote = V(k.get("cote", (1, 0, 0)))
        F, ab = [], [0.0]
        for i in range(nb):
            t = (S[min(i + 1, nb - 1)][0] - S[max(i - 1, 0)][0]).normalized()
            s = cote - t * cote.dot(t)
            if s.length < 0.05:
                s = V((0, 1, 0)) - t * t.y
            s.normalize()
            u = t.cross(s).normalized()
            if F:
                if s.dot(F[-1][0]) < 0:
                    s = -s
                if u.dot(F[-1][1]) < 0:
                    u = -u
                ab.append(ab[-1] + (S[i][0] - S[i - 1][0]).length)
            F.append((s, u))
        self._ligne = ([s[0] for s in S], F, ab, [float(s[1]) for s in S])
        self._memo = {}
        try:
            super().loft(sections, peintre, *a, **k)
        finally:
            self._ligne, self._memo = None, {}

    def _face(self, art, role, pts):
        def poser(a, liste, origine):
            avant, self._art = self._art, a
            bm = self._bm(role)
            self._art = avant
            cache = self.__dict__.setdefault("_sommets", {}).setdefault((a, role, self._serie), {})
            vs, src = [], []
            for p, o in zip(liste, origine):
                c = tuple(round(x, 5) for x in p)
                if c not in cache:
                    cache[c] = bm.verts.new(p)
                if cache[c] not in vs:
                    vs.append(cache[c])
                    src.append(o)
            if len(vs) < 3:
                return
            try:
                f = bm.faces.new(vs)
            except ValueError:
                return
            f.smooth = False
            f[bm.faces.layers.int["serie"]] = self._serie * 2 + (1 if liste is not pts else 0)
            if self._ligne or self._local:
                lq, lu = bm.loops.layers.float_vector["q"], bm.loops.layers.float_vector["u"]
                for l, o in zip(f.loops, src):
                    cle = tuple(round(x, 5) for x in o)
                    if cle not in self._memo:
                        self._memo[cle] = self._place(V(o)) if self._ligne else self._local(V(o))
                    r = self._memo[cle]
                    if r:
                        l[lq] = r[0]
                        l[lu] = r[1]
        poser(art, pts, pts)
        if self._mir:
            inv = list(reversed(pts))
            poser(art[:-1] + "D" if art.endswith("G") else art, [noyau.miroir(p) for p in inv], inv)

    def normaliser(self, centre=None):
        """Comme noyau, mais `centre` = (x, y) du tronc peut remplacer le centre de la boîte (monstre qui tient un grand objet d'un seul côté)."""
        mn, mx = self.boite_englobante()
        k = self.taille / (mx.z - mn.z)
        c = V(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z)) if centre is None else V((centre[0], centre[1], mn.z))
        for bm in self.groupes.values():
            lq, lu = bm.loops.layers.float_vector["q"], bm.loops.layers.float_vector["u"]
            for v in bm.verts:
                v.co = (v.co - c) * k
            for f in bm.faces:
                for l in f.loops:
                    l[lq] = l[lq] * k
                    l[lu] = V((l[lu].x, l[lu].y, l[lu].z * k))
        for n in self.pivots:
            self.pivots[n] = (self.pivots[n] - c) * k
        self.pivots["Racine"] = V((0, 0, 0))
        return k


class Soupe:
    """P, N, Q, U : (n, 3, 3) ; role, art, serie : (n,) ; arete : (n, 3) angle signé (rad, > 0 saillant) du côté opposé au coin k ;
    uv : (n, 3, 2) une fois dépliée."""

    def __init__(self, m):
        self.roles = sorted({r for _, r in m.groupes})
        self.arts = sorted({a for a, _ in m.groupes})
        P, Q, U, R, A, S, L = [], [], [], [], [], [], []
        for (art, role), bm in sorted(m.groupes.items()):
            if not bm.faces:
                continue
            bmesh.ops.triangulate(bm, faces=bm.faces)
            ls, lq, lu = bm.faces.layers.int["serie"], bm.loops.layers.float_vector["q"], bm.loops.layers.float_vector["u"]
            r, a = self.roles.index(role), self.arts.index(art)
            for f in bm.faces:
                P.append([tuple(l.vert.co) for l in f.loops])
                Q.append([tuple(l[lq]) for l in f.loops])
                U.append([tuple(l[lu]) for l in f.loops])
                R.append(r)
                A.append(a)
                S.append(f[ls])
                L.append(f.smooth)
            bm.free()
        m.groupes = {}
        self.P, self.Q, self.U = (np.array(x, np.float64) for x in (P, Q, U))
        self.role, self.art, self.serie = np.array(R), np.array(A), np.array(S)
        self.lisse = np.array(L)
        aire = np.linalg.norm(np.cross(self.P[:, 1] - self.P[:, 0], self.P[:, 2] - self.P[:, 0]), axis=1) / 2
        self._garder(aire > 1e-9)
        self.uv = None
        self._composantes()
        self._normales()

    def _garder(self, ok):
        for n in ("P", "Q", "U", "role", "art", "serie", "lisse"):
            setattr(self, n, getattr(self, n)[ok])

    def __len__(self):
        return len(self.P)

    def _composantes(self):
        """Pièces d'un seul tenant (par série) ; oriente les volumes fermés et donne une place le long de la pièce à ce qui n'est pas un loft."""
        n = len(self.P)
        cle = np.concatenate([np.round(self.P.reshape(-1, 3), 4), np.repeat(self.serie, 3)[:, None]], 1)
        _, inv = np.unique(cle, axis=0, return_inverse=True)
        self.som = inv.reshape(n, 3)
        pere = list(range(inv.max() + 1))

        def tete(x):
            while pere[x] != x:
                pere[x] = pere[pere[x]]
                x = pere[x]
            return x
        for a, b, c in self.som.tolist():
            a, b, c = tete(a), tete(b), tete(c)
            pere[b] = a
            pere[tete(c)] = a
        comp = np.array([tete(x) for x in self.som[:, 0].tolist()])
        _, self.piece = np.unique(comp, return_inverse=True)
        ordre = np.argsort(self.piece, kind="stable")
        bornes = np.flatnonzero(np.diff(self.piece[ordre])) + 1
        for ids in np.split(ordre, bornes):
            P = self.P[ids]
            if (self.serie[ids] == 0).all():                     # primitives de noyau : peuvent être à l'envers
                o = P.mean((0, 1))
                vol = np.einsum("ij,ij->i", P[:, 0] - o, np.cross(P[:, 1] - o, P[:, 2] - o)).sum()
                if vol < 0:
                    for t in (self.P, self.Q, self.U):
                        t[ids] = t[ids][:, ::-1]
                    self.som[ids] = self.som[ids][:, ::-1]
                    P = self.P[ids]
            if np.abs(self.U[ids]).sum() > 1e-9:
                continue
            X = P.reshape(-1, 3)
            o = X.mean(0)
            _, _, B = np.linalg.svd(X - o, full_matrices=False)
            if len(B) < 3:
                continue
            q = (X - o) @ B.T                                    # colonnes : long, large, mince
            lo, hi = q[:, 0].min(), q[:, 0].max()
            L = max(hi - lo, 1e-6)
            t = (q[:, 0] - lo) / L
            if np.abs(q[t > 0.75, 1]).max(initial=0) > np.abs(q[t < 0.25, 1]).max(initial=0) + 1e-6:
                t, q[:, 0] = 1 - t, -q[:, 0]
            w = max(np.abs(q[:, 1]).max(), 1e-6)
            self.Q[ids] = np.stack([q[:, 1], q[:, 2], t * L], 1).reshape(-1, 3, 3)
            self.U[ids] = np.stack([t, q[:, 1] / w, np.full(len(t), w)], 1).reshape(-1, 3, 3)

    def _normales(self):
        c = np.cross(self.P[:, 1] - self.P[:, 0], self.P[:, 2] - self.P[:, 0])
        d = np.linalg.norm(c, axis=1)
        self.aire = d / 2
        self.nf = c / np.maximum(d, 1e-12)[:, None]
        self.N = np.repeat(self.nf[:, None], 3, 1)
        if self.lisse.any():
            acc = np.zeros((self.som.max() + 1, 3))
            np.add.at(acc, self.som[self.lisse].reshape(-1), np.repeat(c[self.lisse], 3, 0))
            acc /= np.maximum(np.linalg.norm(acc, axis=1), 1e-12)[:, None]
            self.N[self.lisse] = acc[self.som[self.lisse]]
        # angle des arêtes : côté k = celui qui fait face au coin k
        n = len(self.P)
        a, b = self.som[:, [1, 2, 0]], self.som[:, [2, 0, 1]]
        cle = np.stack([np.minimum(a, b).ravel(), np.maximum(a, b).ravel()], 1)
        _, inv, nb = np.unique(cle, axis=0, return_inverse=True, return_counts=True)
        inv = inv.ravel()
        self.arete = np.zeros(3 * n)
        o = np.argsort(inv, kind="stable")
        deb = np.concatenate([[0], np.cumsum(nb)[:-1]])
        paires = deb[nb == 2]
        i, j = o[paires], o[paires + 1]
        fi, fj = i // 3, j // 3
        ang = np.arccos(np.clip((self.nf[fi] * self.nf[fj]).sum(1), -1, 1))
        oppose = self.P.reshape(-1, 3)[j]                        # coin de l'autre face, hors de l'arête
        s = ((oppose - self.P[fi].mean(1)) * self.nf[fi]).sum(1)
        self.arete[i] = self.arete[j] = np.where(s <= 0, ang, -ang)
        self.arete = self.arete.reshape(n, 3)
        cotes = np.stack([np.linalg.norm(self.P[:, (k + 2) % 3] - self.P[:, (k + 1) % 3], axis=1) for k in range(3)], 1)
        self.haut = 2 * self.aire[:, None] / np.maximum(cotes, 1e-9)

    def bornes(self):
        X = self.P.reshape(-1, 3)
        return X.min(0), X.max(0)


def assembler_squelette(base, plus, msg):
    """Squelette du morphotype + articulations en plus. Une articulation standard citée dans `plus` change de parent. Parents d'abord ; un
    parent inconnu ou une boucle est une ERREUR (l'articulation est alors rattachée à Racine pour pouvoir continuer l'aperçu)."""
    par = dict(base)
    for n, p in plus.items():
        if n == "Racine":
            msg.append(("ERREUR", "ARTICULATIONS_EN_PLUS : « Racine » ne peut pas avoir de parent"))
            continue
        if n in par and par[n] != p:
            msg.append(("info", f"« {n} » change de parent : {par[n]} -> {p}"))
        par[n] = p
    for n, p in list(par.items()):
        if p != "Racine" and p not in par:
            msg.append(("ERREUR", f"ARTICULATIONS_EN_PLUS : « {n} » a un parent inconnu « {p} »"))
            par[n] = "Racine"
    sortie, faits = [], {"Racine"}
    while len(sortie) < len(par):
        prets = [n for n in par if n not in faits and par[n] in faits]
        if not prets:
            reste = [n for n in par if n not in faits]
            n, vus = reste[0], []
            while n not in vus:
                vus.append(n)
                n = par[n]
            msg.append(("ERREUR", "ARTICULATIONS_EN_PLUS : boucle de parents " + " -> ".join(vus[vus.index(n):] + [n])))
            par[n] = "Racine"
            continue
        for n in prets:
            sortie.append((n, par[n]))
            faits.add(n)
    return sortie


def lisser(S, roles, limite=math.radians(50)):
    """Matières « lisse » : ombrage continu entre deux faces d'une même pièce dont l'angle est sous la limite ; leurs arêtes ne sont plus éclaircies."""
    ids = np.flatnonzero(np.isin(S.role, roles))
    if not len(ids):
        return
    par = {}
    for f in ids.tolist():
        for k in range(3):
            par.setdefault((S.som[f, k], S.piece[f]), []).append((f, k))
    c = math.cos(limite)
    for L in par.values():
        F = np.array([f for f, _ in L])
        n = S.nf[F]
        w = ((n @ n.T) > c) * S.aire[F][None]
        q = w @ n
        q /= np.maximum(np.linalg.norm(q, axis=1), 1e-9)[:, None]
        for (f, k), v in zip(L, q):
            S.N[f, k] = v
    m = np.zeros(len(S), bool)
    m[ids] = True
    S.arete[m] = np.where(np.abs(S.arete[m]) < limite, 0.0, S.arete[m])


def construire(mod, morphos):
    """Module du monstre -> (Sculpture normalisée, Soupe, squelette [(nom, parent)], messages)."""
    msg = []
    m = SculptureKit(mod.ID, mod.MORPHOTYPE, mod.HAUTEUR, boss=getattr(mod, "RANG", "").lower() == "boss")
    for role, d in mod.MATIERES.items():
        m.couleur(role, hex_rgb(d["hex"]), "Neon" if est_lueur(role, d) else "SmoothPlastic")
    mod.modele(m)
    m._art = "Racine"
    bouches = m.fermer()
    k = m.normaliser(getattr(mod, "CENTRE", None))
    m.facteur = k
    squelette = assembler_squelette([tuple(x) for x in morphos[mod.MORPHOTYPE]], dict(getattr(mod, "ARTICULATIONS_EN_PLUS", {})), msg)
    connus = {n for n, _ in squelette} | {"Racine"}
    arts = {a for (a, _), bm in m.groupes.items() if len(bm.faces)}
    for a in sorted(arts - connus):
        msg.append(("ERREUR", f"articulation inconnue « {a} » (ni dans {mod.MORPHOTYPE}, ni dans ARTICULATIONS_EN_PLUS)"))
        squelette.append((a, "Racine"))
    if "Racine" in arts:
        msg.append(("ERREUR", "« Racine » ne porte pas de maillage : choisir Bassin ou Corps"))
    par = dict(squelette)
    for n, p in squelette:
        if n not in m.pivots:
            q = p
            while q not in m.pivots and q in par:
                q = par[q]
            m.pivots[n] = V(m.pivots.get(q, (0, 0, 0)))
            msg.append(("ERREUR" if n in arts else "avis", f"pivot « {n} » absent : posé sur celui de « {q} »"))
    for n in m.pivots:
        if n not in par and n != "Racine":
            msg.append(("avis", f"pivot « {n} » inutilisé (articulation hors du squelette)"))
    s = Soupe(m)
    s.id = mod.ID
    s.mat = []
    lueurs = [r for r in s.roles if est_lueur(r, mod.MATIERES[r])]
    for r in s.roles:
        d = dict(mod.MATIERES[r])
        d["rgb"] = np.array(hex_rgb(d["hex"]), float) / 255
        d["lueur"] = r in lueurs
        d["role"] = r
        d["piece"] = "peau" if r not in lueurs else (r if r.startswith("lueur") else "lueur" if len(lueurs) == 1 else f"lueur_{r}")
        s.mat.append(d)
    lisser(s, [i for i, d in enumerate(s.mat) if d.get("lisse")])
    s.est_lueur = np.array([d["lueur"] for d in s.mat])[s.role]
    par = dict(squelette)
    listees = set(getattr(mod, "CACHEES", ()))
    for n in sorted(listees - set(par)):
        msg.append(("ERREUR", f"CACHEES : articulation inconnue « {n} »"))

    def cachee(n):
        while n in par:
            if n in listees:
                return True
            n = par[n]
        return False
    s.cachees = {n for n in par if cachee(n)}
    s.cache = np.array([a in s.cachees for a in s.arts])[s.art]
    msg.append(("info", f"échelle appliquée x{k:.3f}, {bouches} bouts ouverts bouchés"))
    return m, s, squelette, msg


def est_lueur(role, d):
    return d.get("matiere") == "lueur" or role.startswith("lueur")
