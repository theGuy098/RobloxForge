"""Sculpture à facettes (agent bestiaire_b) : par-dessus noyau.Modele, des volumes continus « taillés » et peints face par face.

- loft : volume continu le long d'une ligne de sections (centre, demi-largeur, demi-hauteur...), facettes plates, rôle de couleur choisi
  par face (`peintre`), articulation choisie par tronçon (`arts`). C'est l'outil principal : corps, tête, mâchoire, membre, corne, feuille.
- miroir : tout ce qui est fait dans `with m.miroir():` est aussi posé à droite (suffixe d'articulation G -> D).
- oeil, griffe, patte, crocs, plaque : le vocabulaire des références (yeux en amande sous une arcade, grosses griffes claires, dents).
Même repère que noyau : avant -Y, haut +Z, gauche du monstre +X (« G »)."""
import contextlib
import math
from types import SimpleNamespace as NS

import bmesh
import bpy
from mathutils import Vector as V
from mathutils.bvhtree import BVHTree

import noyau


def hasard(*p):
    """Pseudo-hasard stable dans [-1, 1]."""
    x = math.sin(sum(v * k for v, k in zip(p, (12.9898, 78.233, 37.719, 4.581)))) * 43758.5453
    return (x - math.floor(x)) * 2 - 1


def courbe(sections, k=3):
    """Catmull-Rom sur des sections (centre, nombres...) : k tronçons entre deux sections. Garde les extrémités."""
    lignes = [[*V(s[0]), *s[1:]] for s in sections]
    n = len(lignes)
    res = []
    for i in range(n - 1):
        a, b, c, d = lignes[max(i - 1, 0)], lignes[i], lignes[i + 1], lignes[min(i + 2, n - 1)]
        for j in range(k):
            t = j / k
            res.append([0.5 * (2 * q + (r - p) * t + (2 * p - 5 * q + 4 * r - s) * t * t + (3 * q - p - 3 * r + s) * t ** 3)
                        for p, q, r, s in zip(a, b, c, d)])
    res.append(lignes[-1])
    return [(V(r[:3]), *[max(0.0, x) for x in r[3:]]) for r in res]


class Sculpture(noyau.Modele):
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self._mir = False

    @contextlib.contextmanager
    def miroir(self):
        self._mir = True
        try:
            yield self
        finally:
            self._mir = False

    # ------------------------------------------------------------ dépôt des faces
    def _face(self, art, role, pts):
        def poser(a, liste):
            avant, self._art = self._art, a
            bm = self._bm(role)
            self._art = avant
            cache = self.__dict__.setdefault("_sommets", {}).setdefault((a, role, self._serie), {})
            vs = []
            for p in liste:
                c = tuple(round(x, 5) for x in p)
                if c not in cache:
                    cache[c] = bm.verts.new(p)
                if cache[c] not in vs:
                    vs.append(cache[c])
            if len(vs) >= 3:
                try:
                    bm.faces.new(vs).smooth = False
                except ValueError:
                    pass
        poser(art, pts)
        if self._mir:
            poser(art[:-1] + "D" if art.endswith("G") else art, [noyau.miroir(p) for p in reversed(pts)])

    def _verser(self, faces):
        """faces : liste de (art, role, [points]) d'un volume fermé ou presque, déjà orientées vers l'extérieur."""
        self._serie = getattr(self, "_serie", 0) + 1
        for art, role, pts in faces:
            self._face(art, role, pts)

    # ------------------------------------------------------------ volume principal
    def loft(self, sections, peintre="corps", n=8, debut="rond", fin="rond", arts=None, phase=0.0, exposant=1.0, bruit=0.0,
             cote=(1, 0, 0), haut=(0, 0, 1), decale=False, profils=None, plans=None, joint=0.5):
        """sections : (centre, demi-largeur, demi-hauteur[, demi-hauteur du dessous]).
        peintre : rôle, ou fonction(f) -> rôle ; f.t 0..1 le long, f.i tronçon, f.h -1 (dessous) .. 1 (dessus), f.c -1..1 (côté), f.p centre.
        arts : liste d'articulations, une par tronçon (défaut : celle du bloc `with m.art`). debut/fin : rond, plat, pointe, rien.
        exposant < 1 : section plus carrée. profils : {index de section: [(x, z)] * n} unitaire. plans : {index : normale} (coupe inclinée)."""
        S = [(V(s[0]), s[1], s[2], s[3] if len(s) > 3 else s[2]) for s in sections]
        nb = len(S)
        cote, haut = V(cote), V(haut)
        tang, reperes = [], []
        for i in range(nb):
            a, b = S[max(i - 1, 0)][0], S[min(i + 1, nb - 1)][0]
            t = (b - a).normalized()
            if plans and i in plans:
                t = V(plans[i]).normalized()
            tang.append(t)
            s = cote - t * cote.dot(t)
            if s.length < 0.05:
                s = V((0, 1, 0)) - t * t.y
            s.normalize()
            u = t.cross(s).normalized()
            if i == 0:
                d = u.dot(haut)
                if (d if abs(d) > 0.35 else u.dot(V((0, -1, 0)))) < 0:
                    u = -u
            else:
                if s.dot(reperes[-1][0]) < 0:
                    s = -s
                if u.dot(reperes[-1][1]) < 0:
                    u = -u
            reperes.append((s, u))
        premier = 1 if debut == "pointe" else 0
        dernier = nb - 2 if fin == "pointe" else nb - 1

        def anneau(i, ech=1.0, avance=0.0):
            c, l, h, b = S[i]
            s, u = reperes[i]
            pts = []
            for k in range(n):
                th = (k + phase + (0.5 if decale and i % 2 else 0.0)) / n * math.tau
                x, z = math.cos(th), math.sin(th)
                if profils and i in profils:
                    x, z = profils[i][k]
                elif exposant != 1.0:
                    x = math.copysign(abs(x) ** exposant, x)
                    z = math.copysign(abs(z) ** exposant, z)
                p = c + tang[i] * avance + s * (x * l * ech) + u * (z * (h if z > 0 else b) * ech)
                if bruit:
                    q = (round(abs(p.x), 3), round(p.y, 3), round(p.z, 3))
                    d = V((x * l, 0, z * h)).length * bruit * hasard(*q)
                    p = p + (s * x + u * z) * d
                pts.append(p)
            return pts

        R = {i: anneau(i) for i in range(premier, dernier + 1)}
        arts = arts or [self._art] * max(1, nb - 1)
        faces = []

        def peindre(i, pts, t):
            c = sum(pts, V()) / len(pts)
            j = min(max(i, 0), nb - 1)
            s, u = reperes[j]
            o = S[j][0].lerp(S[min(j + 1, nb - 1)][0], 0.5)
            d = c - o
            x, z = d.dot(s) / max(S[j][1], 1e-3), d.dot(u) / max(S[j][2], 1e-3)
            q = math.hypot(x, z) or 1
            f = NS(t=t, i=i, h=z / q, c=x / q, p=c, x=abs(c.x))
            role = peintre(f) if callable(peintre) else peintre
            faces.append((arts[min(max(i, 0), len(arts) - 1)], role, pts))

        for i in range(premier, dernier):
            A, B = R[i], R[i + 1]
            t = (i + 0.5) / (nb - 1)
            for k in range(n):
                j = (k + 1) % n
                if decale:
                    if i % 2 == 0:
                        peindre(i, [A[k], A[j], B[k]], t)
                        peindre(i, [A[j], B[j], B[k]], t)
                    else:
                        peindre(i, [A[k], B[j], B[k]], t)
                        peindre(i, [A[k], A[j], B[j]], t)
                else:
                    # quadrilatère gauche : diagonale la plus courte, symétrique
                    if (A[k] - B[j]).length <= (A[j] - B[k]).length + 1e-4:
                        T = ([A[k], A[j], B[j]], [A[k], B[j], B[k]])
                    else:
                        T = ([A[k], A[j], B[k]], [A[j], B[j], B[k]])
                    n1 = (T[0][1] - T[0][0]).cross(T[0][2] - T[0][0]).normalized()
                    n2 = (T[1][1] - T[1][0]).cross(T[1][2] - T[1][0]).normalized()
                    if n1.dot(n2) > 0.9995:
                        peindre(i, [A[k], A[j], B[j], B[k]], t)
                    else:
                        peindre(i, T[0], t)
                        peindre(i, T[1], t)
            if arts[min(i, len(arts) - 1)] != arts[min(i + 1, len(arts) - 1)] and i + 1 < dernier and joint:
                # bouchon bombé des deux côtés de l'articulation : pas de trou quand le corps plie
                c, r = S[i + 1][0], min(S[i + 1][1], S[i + 1][2])
                for k in range(n):
                    j = (k + 1) % n
                    peindre(i, [B[k], B[j], c + tang[i + 1] * r * joint], t)
                    peindre(i + 1, [B[j], B[k], c - tang[i + 1] * r * joint], t)

        def bout(i, sens, mode, i_p):
            A = R[i]
            t = 0.0 if sens < 0 else 1.0
            if mode == "rien":                               # bout ouvert : noté, et bouché par fermer() s'il se voit
                ouverts.append((A if sens > 0 else list(reversed(A)), i_p, t))
                return
            if mode == "pointe":
                p = S[0][0] if sens < 0 else S[-1][0]
                for k in range(n):
                    j = (k + 1) % n
                    peindre(i_p, [A[k], A[j], p] if sens > 0 else [A[j], A[k], p], t)
                return
            if mode == "plat":
                peindre(i_p, A if sens > 0 else list(reversed(A)), t)
                return
            r = min(S[i][1], (S[i][2] + S[i][3]) / 2)
            M = anneau(i, 0.72, sens * r * 0.42)
            for k in range(n):
                j = (k + 1) % n
                peindre(i_p, [A[k], A[j], M[j], M[k]] if sens > 0 else [A[j], A[k], M[k], M[j]], t)
            peindre(i_p, M if sens > 0 else list(reversed(M)), t)

        ouverts = []
        bout(premier, -1, debut, 0)
        bout(dernier, 1, fin, nb - 2)
        nf = len(faces)
        for pts, i_p, t in ouverts:
            peindre(i_p, pts, t)
        # orientation : volume signé du tout, bouts compris (vers l'extérieur si positif)
        vol = 0.0
        o = S[nb // 2][0]
        for _, _, pts in faces:
            for q in range(1, len(pts) - 1):
                vol += (pts[0] - o).dot((pts[q] - o).cross(pts[q + 1] - o))
        if vol < 0:
            faces = [(a, r, list(reversed(p))) for a, r, p in faces]
        self.__dict__.setdefault("_ouverts", []).extend((f, self._mir) for f in faces[nf:])
        self._verser(faces[:nf])

    def fermer(self):
        """À appeler une fois le monstre fini : bouche les bouts ouverts (debut/fin = "rien") qui sortent de la matière. Roblox ne dessine
        pas l'envers des faces : un bout ouvert visible est un trou. Un bout planté dans un volume reste ouvert (rien à voir)."""
        vs, ps = [], []
        for bm in self.groupes.values():
            for f in bm.faces:
                co = [v.co.copy() for v in f.verts]
                ps.append(list(range(len(vs), len(vs) + len(co))))
                vs += co
        arbre, poses = BVHTree.FromPolygons(vs, ps), 0
        for (art, role, pts), mir in self.__dict__.pop("_ouverts", []):
            c = sum(pts, V()) / len(pts)
            nrm = (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()

            a = (pts[0] - c).normalized()
            b = nrm.cross(a)
            rayons = [nrm] + [nrm * math.cos(e) + (a * math.cos(k * math.tau / 7) + b * math.sin(k * math.tau / 7)) * math.sin(e) for e in (0.7, 1.25) for k in range(7)]
            # vu de dehors : un rayon parti du bout s'échappe sans rien toucher
            if not any(arbre.ray_cast(p + nrm * 0.003, d)[0] is None for p in [c] + [c.lerp(q, 0.75) for q in pts] for d in rayons):
                continue
            avant, self._mir = self._mir, mir
            self._verser([(art, role, pts)])
            self._mir = avant
            poses += 1
        return poses

    # ------------------------------------------------------------ détails
    def dome(self, role, contour, normale, releve=0.0, fond=0.1, centre=None):
        """Pastille : contour (points 3D) face à `normale`, flancs vers l'intérieur (`fond`), centre relevé de `releve` (éventail)."""
        nrm = V(normale).normalized()
        c = V(centre) if centre is not None else sum((V(p) for p in contour), V()) / len(contour)
        pts = [V(p) for p in contour]
        aire = sum(((pts[i] - c).cross(pts[(i + 1) % len(pts)] - c)).dot(nrm) for i in range(len(pts)))
        if aire < 0:
            pts.reverse()
        faces = []
        for i in range(len(pts)):
            a, b = pts[i], pts[(i + 1) % len(pts)]
            if releve:
                faces.append((self._art, role, [a, b, c + nrm * releve]))
            if fond:
                faces.append((self._art, role, [b, a, a - nrm * fond, b - nrm * fond]))
        if not releve:
            faces.append((self._art, role, pts))
        if fond:
            self.__dict__.setdefault("_ouverts", []).append(((self._art, role, [p - nrm * fond for p in reversed(pts)]), self._mir))
        self._verser(faces)

    def plaque(self, role, contour, epaisseur, normale=None, releve=0.0, role2=None):
        """Lame plate à deux faces (nageoire, membrane, écaille) ; `releve` : centre bombé (contour convexe). role2 : face arrière."""
        pts = [V(p) for p in contour]
        c = sum(pts, V()) / len(pts)
        nrm = V(normale).normalized() if normale else (pts[1] - pts[0]).cross(pts[2] - pts[0]).normalized()
        if sum(((pts[i] - c).cross(pts[(i + 1) % len(pts)] - c)).dot(nrm) for i in range(len(pts))) < 0:
            pts.reverse()
        faces, e = [], nrm * epaisseur / 2
        n = len(pts)
        for i in range(n):
            a, b = pts[i], pts[(i + 1) % n]
            faces.append((self._art, role, [b + e, a + e, a - e, b - e]))
            if releve:
                faces.append((self._art, role, [a + e, b + e, c + e + nrm * releve]))
                faces.append((self._art, role2 or role, [b - e, a - e, c - e - nrm * releve]))
        if not releve:
            faces.append((self._art, role, [p + e for p in pts]))
            faces.append((self._art, role2 or role, [p - e for p in reversed(pts)]))
        self._verser(faces)

    def corne(self, role, pts, r, n=5, plat=1.0, debut="rien", cote=(1, 0, 0), renfle=1.0):
        """Corne, griffe, épine, feuille : s'affine le long de `pts` jusqu'à la pointe. plat < 1 : lame. renfle : rayon du milieu."""
        k = len(pts)
        sec = []
        for i, p in enumerate(pts):
            f = 1 - i / (k - 1)
            q = r * (f ** 0.75) * (renfle if 0 < i < k - 1 else 1.0)
            sec.append((p, q, q * plat))
        self.loft(sec, role, n=n, debut=debut, fin="pointe", cote=cote)

    def griffe(self, role, base, direction, longueur, r, n=5, chute=0.35):
        """Grosse griffe claire et facettée, courbée vers le bas."""
        b, d = V(base), V(direction).normalized()
        bas = V((0, 0, -1))
        lat = d.cross(V((0, 0, 1)))
        lat = lat.normalized() if lat.length > 0.05 else V((1, 0, 0))
        self.loft([(b, r * 0.8, r * 0.8), (b + d * longueur * 0.35 + V((0, 0, r * 0.1)), r, r * 1.05),
                   (b + d * longueur + bas * longueur * chute, 0, 0)], role, n=n, debut="rien", fin="pointe", cote=lat)

    def patte(self, role, c, l, L, h, griffes="ivoire", doigts=3, gl=0.45, direction=(0, -1, 0), orteils=True, gr=None):
        """Grosse patte : bloc facetté posé au sol en `c` (centre au sol), orteils ronds, griffes claires."""
        c, d = V(c), V(direction).normalized()
        lat = d.cross(V((0, 0, 1))).normalized()
        z = V((0, 0, 1))
        self.loft([(c - d * L * 0.5 + z * h * 0.42, l * 0.72, h * 0.5, h * 0.42), (c - d * L * 0.1 + z * h * 0.42, l * 0.95, h * 0.68, h * 0.42),
                   (c + d * L * 0.3 + z * h * 0.36, l, h * 0.42, h * 0.36)], role, n=8, phase=0.5, debut="rond", fin="rond", exposant=0.8, cote=lat)
        r = gr or l / doigts * 0.62
        for k in range(doigts):
            x = (k - (doigts - 1) / 2) / max(1, (doigts - 1) / 2) * l * 0.68 if doigts > 1 else 0
            e = (d + lat * x / l * 0.35).normalized()
            p = c + lat * x + d * L * (0.42 - 0.05 * abs(x / l)) + z * h * 0.34
            if orteils:
                self.loft([(p - e * r * 0.8, r * 1.15, r * 1.2, h * 0.34), (p + e * r * 0.9, r * 1.2, r * 1.15, h * 0.34)], role, n=6, debut="rien", fin="rond", cote=lat)
            self.griffe(griffes, p + e * r * (1.2 if orteils else 0.2), e, gl, r * 0.85, chute=(h * 0.34 - 0.0) / gl * 0.85)

    def oeil(self, c, normale, l, h, incl=0.35, iris="oeil", contour="sombre", pupille="sombre", reflet="ivoire", fente=True, vers=1, cerne=1.3, poser=True, barre=False):
        """Oeil en amande posé sur la peau : cerne sombre, iris vif, pupille, reflet. incl > 0 : coin externe relevé (regard dur).
        vers : +1 si l'oeil est à gauche (+X). Sous `with m.miroir()`, ne décrire que le gauche."""
        nrm = V(normale).normalized()
        ext = V((vers, 0, 0)) - nrm * nrm.x * vers
        ext.normalize()
        hau = nrm.cross(ext)
        if hau.z < 0:
            hau = -hau
        ext2 = (ext * math.cos(incl) + hau * math.sin(incl)).normalized()
        hau2 = (hau * math.cos(incl) - ext * math.sin(incl)).normalized()
        c = V(c)

        def forme(e, dx=0.0, dn=0.0):
            f = ((-1.0, -0.15), (-0.45, 0.42), (0.35, 0.55), (1.0, 0.42), (0.6, -0.42), (-0.25, -0.6))
            return [c + nrm * dn + ext2 * (x * l * e + dx) + hau2 * (y * h * e) for x, y in f]
        if poser:                                            # sort l'oeil de la peau : aucun relief ne le recouvre
            ecarts = []
            for q in forme(0.95) + [c]:
                touche = self.surface(q + nrm * l * 2.5, -nrm, strict=False)
                if touche:
                    ecarts.append((touche[0] - q).dot(nrm))
            if ecarts:
                c = c + nrm * (max(ecarts) + 0.02 * l)
        if contour:
            self.dome(contour, forme(cerne), nrm, fond=0.6 * l)
        self.dome(iris, forme(1.0, 0, 0.05 * l), nrm, releve=0.12 * l, fond=0.06 * l)
        o = c + nrm * l * 0.16 - ext2 * l * 0.12
        if pupille:
            lp = l * (0.17 if fente else 0.36)
            hp = h * (0.52 if fente else 0.42)
            if barre:                                        # pupille horizontale de chèvre
                lp, hp = l * 0.5, h * 0.2
            self.dome(pupille, [o + hau2 * hp, o + ext2 * lp, o - hau2 * hp * 0.95, o - ext2 * lp], nrm, releve=0.05 * l, fond=0.06 * l)
        if reflet:
            q = o + nrm * l * 0.07 + hau2 * h * 0.22 + ext2 * l * 0.2
            r = l * 0.13
            self.dome(reflet, [q + hau2 * r, q + ext2 * r, q - hau2 * r, q - ext2 * r], nrm, releve=0.0, fond=0.05 * l)

    def crocs(self, role, bases, direction, longueur, r, n=4):
        """Dents : pyramides plantées aux points `bases`. longueur : nombre ou liste."""
        d = V(direction).normalized()
        for i, b in enumerate(bases):
            L = longueur[i] if isinstance(longueur, (list, tuple)) else longueur
            b = V(b)
            q = r * (0.75 + 0.25 * L / (max(longueur) if isinstance(longueur, (list, tuple)) else longueur))
            self.loft([(b - d * L * 0.15, q, q), (b + d * L, 0, 0)], role, n=n, debut="rien", fin="pointe", phase=0.5)

    def bloc(self, role, c, r, n=7, bruit=0.0, axe=(0, 1, 0), exposant=1.0, k=3):
        """Volume ovoïde facetté de demi-axes r = (x, y, z) (muscle, caillou, bulbe) : loft à k + 2 anneaux le long de `axe`."""
        c, a = V(c), V(axe).normalized()
        ra = V((abs(a.x) * r[0], abs(a.y) * r[1], abs(a.z) * r[2])).length
        lat = V((1, 0, 0)) if abs(a.x) < 0.8 else V((0, 1, 0))
        s = (lat - a * lat.dot(a)).normalized()
        u = a.cross(s)
        rs = V((s.x * r[0], s.y * r[1], s.z * r[2])).length
        ru = V((u.x * r[0], u.y * r[1], u.z * r[2])).length
        sec = [(c - a * ra, 0, 0)]
        for i in range(k):
            th = (i + 0.72) / (k + 0.44) * math.pi
            sec.append((c - a * ra * math.cos(th), rs * math.sin(th) ** 0.85, ru * math.sin(th) ** 0.85))
        sec.append((c + a * ra, 0, 0))
        self.loft(sec, role, n=n, debut="pointe", fin="pointe", bruit=bruit, cote=lat, exposant=exposant)

    # ------------------------------------------------------------ lecture de la surface
    def surface(self, origine, direction, strict=True):
        """Point et normale de la peau déjà construite touchée par le rayon (pour poser un oeil, une dent, une écaille)."""
        vs, ps = [], []
        for bm in self.groupes.values():
            for f in bm.faces:
                ps.append(list(range(len(vs), len(vs) + len(f.verts))))
                vs += [v.co.copy() for v in f.verts]
        d = V(direction).normalized()
        p, nrm, _, _ = BVHTree.FromPolygons(vs, ps).ray_cast(V(origine), d)
        if p is None and not strict:
            return None
        assert p is not None, f"{self.id}: rayon dans le vide {tuple(origine)}"
        return p, (nrm if nrm.dot(d) < 0 else -nrm)

    # ------------------------------------------------------------ sortie (les faces sont déjà orientées : pas de recalcul)
    def construire_objets(self, parent=None):
        racine = bpy.data.objects.new(f"Monstre_{self.id}", None)
        bpy.context.scene.collection.objects.link(racine)
        rapport = {}
        for (art, role), bm in sorted(self.groupes.items()):
            if not bm.faces:
                continue
            bmesh.ops.triangulate(bm, faces=bm.faces)
            nom = f"Monstre_{self.id}__{art}__{role}"
            mesh = bpy.data.meshes.new(nom)
            bm.to_mesh(mesh)
            co = [vt.co for vt in bm.verts]
            mn = V([min(c[i] for c in co) for i in range(3)])
            mx = V([max(c[i] for c in co) for i in range(3)])
            tris = len(bm.faces)
            bm.free()
            d = self.roles[role]
            mat = noyau.materiau(f"{self.id}_{role}", d["rgb"])
            if d["mat"] == "Neon":
                b = mat.node_tree.nodes["Principled BSDF"]
                b.inputs["Emission Color"].default_value = b.inputs["Base Color"].default_value
                b.inputs["Emission Strength"].default_value = 0.55
            mesh.materials.append(mat)
            obj = bpy.data.objects.new(nom, mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.parent = racine
            rapport[nom] = {"articulation": art, "role": role, "tris": tris, "centre": [round(x, 4) for x in ((mn + mx) / 2)],
                            "taille": [round(x, 4) for x in (mx - mn)]}
        self.groupes = {}
        return racine, rapport
