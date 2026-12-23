"""Noyau de construction des monstres v2 : un modèle = des pièces (articulation, rôle de couleur).

Repère de travail (Blender) : Z haut, le monstre regarde vers -Y, sa gauche est +X ("G" = +X, "D" = -X).
Unité : le stud. Chaque pièce est un maillage `Monstre_<id>__<Articulation>__<role>` dont les sommets sont dans le repère
du modèle (origine au sol, au centre de la boîte). Les pivots sont dans le même repère (voir docs/monstres/contrat_modeles.md).

Primitives (toutes lissées sauf `plat=True`) : ell, tube, cone, boite, cristal, plumes, oeil, doigts, fil.
"""
import contextlib
import math

import bmesh
import bpy
from mathutils import Matrix, Vector

V = Vector
COTES = (("G", 1.0), ("D", -1.0))
LIMITE_PIECES = 40          # contrat §5 : au plus 40 MeshParts par modèle
LIMITE_TRIS = 3500          # budget demandé : 1 500 à 3 500 triangles (5 000 pour un boss)
LIMITE_TRIS_BOSS = 5000


def miroir(p):
    return V((-p[0], p[1], p[2]))


def repere(axe, haut=(0, 0, 1)):
    """Matrice 3x3 dont X suit `axe`, Z approche `haut`."""
    x = V(axe).normalized()
    z = V(haut) - x * V(haut).dot(x)
    if z.length < 1e-4:
        z = V((0, 1, 0)) - x * x.y
    z.normalize()
    y = z.cross(x)
    return Matrix((x, y, z)).transposed()


class Modele:
    def __init__(self, ident, morphotype, taille, boss=False, finesse=1.0):
        self.finesse = finesse        # 1.0 = détail voulu ; réduit par construire.py tant que le budget de triangles est dépassé
        self.id = ident
        self.morphotype = morphotype
        self.taille = taille          # hauteur visée (size du bestiaire), en studs
        self.boss = boss
        self.roles = {}               # role -> {"rgb": (r,g,b), "mat": "Plastic"}
        self.groupes = {}             # (articulation, role) -> bmesh
        self.pivots = {}
        self._art = "Racine"
        self._temp = None             # bmesh provisoire pendant un bloc `tons` (voir plus bas)

    # ------------------------------------------------------------ structure
    def couleur(self, role, rgb, mat="Plastic"):
        self.roles[role] = {"rgb": tuple(int(c) for c in rgb), "mat": mat}

    def pivot(self, nom, p):
        self.pivots[nom] = V(p)

    def pivot2(self, nom, p):
        """Pose nom+G en p (x >= 0 = gauche du monstre) et nom+D en miroir."""
        self.pivots[nom + "G"] = V(p)
        self.pivots[nom + "D"] = miroir(p)

    @contextlib.contextmanager
    def art(self, nom):
        avant = self._art
        self._art = nom
        try:
            yield self
        finally:
            self._art = avant

    def _bm(self, role):
        if self._temp is not None:                  # bloc `tons` : tout est d'abord construit ici, puis réparti par rôle
            return self._temp
        assert role in self.roles, f"{self.id}: rôle inconnu {role}"
        cle = (self._art, role)
        if cle not in self.groupes:
            self.groupes[cle] = bmesh.new()
        return self.groupes[cle]

    @staticmethod
    def _lisser(faces, lisse):
        for f in faces:
            f.smooth = lisse

    # ------------------------------------------------------------ primitives
    def ell(self, role, c, r, axe=None, haut=(0, 0, 1), rot=None, u=10, v=6, plat=False):
        """Ellipsoïde de centre c, demi-axes r=(a,b,c). `axe` : direction de a ; sinon `rot` = Euler (rx, ry, rz)."""
        bm = self._bm(role)
        u, v = max(6, round(u * self.finesse)), max(4, round(v * self.finesse))
        if axe is not None:
            R = repere(axe, haut)
        elif rot is not None:
            from mathutils import Euler
            R = Euler(rot, "XYZ").to_matrix()
        else:
            R = Matrix.Identity(3)
        # le pôle de create_uvsphere est sur Z : on le range sur l'axe le plus court pour des pôles discrets
        M = Matrix.Translation(V(c)) @ R.to_4x4() @ Matrix.Diagonal((r[0], r[1], r[2], 1))
        g = bmesh.ops.create_uvsphere(bm, u_segments=u, v_segments=v, radius=1.0, matrix=M)
        faces = {f for vt in g["verts"] for f in vt.link_faces}
        self._lisser(faces, not plat)

    def boule(self, role, c, r, u=8, v=5):
        self.ell(role, c, (r, r, r), u=u, v=v)

    def boite(self, role, c, taille, axe=None, haut=(0, 0, 1), rot=None, plat=True):
        bm = self._bm(role)
        if axe is not None:
            R = repere(axe, haut)
        elif rot is not None:
            from mathutils import Euler
            R = Euler(rot, "XYZ").to_matrix()
        else:
            R = Matrix.Identity(3)
        M = Matrix.Translation(V(c)) @ R.to_4x4() @ Matrix.Diagonal((taille[0], taille[1], taille[2], 1))
        g = bmesh.ops.create_cube(bm, size=1.0, matrix=M)
        faces = {f for vt in g["verts"] for f in vt.link_faces}
        self._lisser(faces, not plat)

    def tube(self, role, pts, rayons, cotes=6, debut="rond", fin="rond", ref=(1, 0, 0), plat=False):
        """Tube le long de la ligne brisée `pts`. rayons : un nombre ou (largeur, épaisseur) par point.
        debut/fin : "rond", "plat", "rien" ou "pointe" (le dernier point est alors la pointe, rayon ignoré)."""
        bm = self._bm(role)
        if cotes > 4:
            cotes = max(4, round(cotes * self.finesse))
        pts = [V(p) for p in pts]
        n = len(pts)
        rayons = [(r, r) if isinstance(r, (int, float)) else tuple(r) for r in rayons]
        assert len(rayons) == n, f"{self.id}: tube pts/rayons"
        ref = V(ref)
        anneaux = []
        faces = []

        def anneau(p, t, rw, rh, echelle=1.0):
            s = ref - t * ref.dot(t)
            if s.length < 1e-4:
                s = V((0, 1, 0)) - t * t.y
                if s.length < 1e-4:
                    s = V((0, 0, 1))
            s.normalize()
            o = t.cross(s)
            return [bm.verts.new(p + (s * math.cos(k / cotes * math.tau) * rw + o * math.sin(k / cotes * math.tau) * rh) * echelle)
                    for k in range(cotes)]

        tang = []
        for i in range(n):
            if i == 0:
                t = pts[1] - pts[0]
            elif i == n - 1:
                t = pts[-1] - pts[-2]
            else:
                t = pts[i + 1] - pts[i - 1]
            tang.append(t.normalized())
        premier, dernier = 0, n - 1
        if fin == "pointe":
            dernier = n - 2
        for i in range(premier, dernier + 1):
            anneaux.append(anneau(pts[i], tang[i], rayons[i][0], rayons[i][1]))
        for i in range(len(anneaux) - 1):
            for k in range(cotes):
                j = (k + 1) % cotes
                faces.append(bm.faces.new((anneaux[i][k], anneaux[i][j], anneaux[i + 1][j], anneaux[i + 1][k])))

        def bouchon(idx, sens, mode):
            p, t = pts[idx], tang[idx] * sens
            rw, rh = rayons[idx]
            ring = anneaux[0] if sens < 0 else anneaux[-1]
            if mode == "rien":
                return
            if mode == "plat":
                faces.append(bm.faces.new(ring if sens > 0 else list(reversed(ring))))
                return
            rm = (rw + rh) / 2
            moyen = anneau(p + t * rm * 0.5, tang[idx], rw, rh, 0.78)
            haut = bm.verts.new(p + t * rm * 0.95)
            for k in range(cotes):
                j = (k + 1) % cotes
                faces.append(bm.faces.new((ring[k], ring[j], moyen[j], moyen[k])))
                faces.append(bm.faces.new((moyen[k], moyen[j], haut)))

        if debut != "pointe":
            bouchon(0, -1, debut)
        if fin == "pointe":
            apex = bm.verts.new(pts[-1])
            for k in range(cotes):
                j = (k + 1) % cotes
                faces.append(bm.faces.new((anneaux[-1][k], anneaux[-1][j], apex)))
        else:
            bouchon(n - 1, 1, fin)
        self._lisser(faces, not plat)

    def cone(self, role, base, pointe, r, cotes=6, plat=False, debut="plat"):
        self.tube(role, [base, pointe], [r, r], cotes=cotes, debut=debut, fin="pointe", plat=plat)

    def cristal(self, role, base, axe, h, r, cotes=5):
        """Prisme à pointe, facettes plates (cristaux de sel, de géode)."""
        a = V(axe).normalized()
        b = V(base)
        self.tube(role, [b, b + a * h * 0.18, b + a * h], [r * 0.7, r, 0], cotes=cotes, debut="plat", fin="pointe", plat=True)

    def plumes(self, role, base, axe, haut, n, longueur, largeur, ouverture, epaisseur=0.05, pas=None, ondul=0.0, u=6, v=4):
        """Éventail de n plumes (ellipsoïdes plats) partant de `base`, dirigées vers `axe`, réparties sur `ouverture` radians
        autour de l'axe `haut`. longueur/largeur : nombre ou (premier, dernier)."""
        axe, haut = V(axe).normalized(), V(haut).normalized()
        lat = haut.cross(axe).normalized()
        for i in range(n):
            f = 0.0 if n == 1 else i / (n - 1)
            ang = (f - 0.5) * ouverture
            d = (axe * math.cos(ang) + lat * math.sin(ang)).normalized()
            L = longueur[0] + (longueur[1] - longueur[0]) * f if isinstance(longueur, tuple) else longueur
            W = largeur[0] + (largeur[1] - largeur[0]) * f if isinstance(largeur, tuple) else largeur
            d = (d + haut * ondul * ((i % 2) - 0.5)).normalized()
            self.ell(role, V(base) + d * L * 0.5, (L * 0.5, W * 0.5, epaisseur), axe=d, haut=haut, u=u, v=v)

    def oeil(self, c, r, regard, iris="oeil", pupille="sombre", paupiere=None, reflet="ivoire"):
        """Oeil intégré : iris ovale enfoncé dans la tête, pupille, reflet, paupière lourde optionnelle (rôle de fourrure/peau)."""
        c, d = V(c), V(regard).normalized()
        self.ell(iris, c, (r * 0.55, r, r * 0.8), axe=d, haut=(0, 0, 1), u=8, v=5)
        if pupille:
            self.ell(pupille, c + d * r * 0.30, (r * 0.28, r * 0.5, r * 0.5), axe=d, u=6, v=4)
        if reflet:
            self.ell(reflet, c + d * r * 0.34 + V((0, 0, r * 0.35)) + d.cross(V((0, 0, 1))).normalized() * r * 0.2,
                     (r * 0.13, r * 0.18, r * 0.18), axe=d, u=5, v=3)
        if paupiere:
            self.ell(paupiere, c + V((0, 0, r * 0.45)) - d * r * 0.1, (r * 0.75, r * 1.18, r * 0.55), axe=d, u=8, v=4)

    def doigts(self, role, paume, axe, haut, n, longueur, rayon, ecart, courbe=0.25):
        """n doigts (tubes courts, bout rond) partant de `paume`, écartés latéralement de `ecart` au total."""
        axe, haut = V(axe).normalized(), V(haut).normalized()
        lat = haut.cross(axe).normalized()
        for i in range(n):
            f = 0.0 if n == 1 else i / (n - 1) - 0.5
            base = V(paume) + lat * ecart * f
            milieu = base + axe * longueur * 0.55 + haut * -courbe * longueur * 0.1
            bout = base + axe * longueur + haut * -courbe * longueur * 0.35 + lat * f * 0.1 * longueur
            self.tube(role, [base, milieu, bout], [rayon, rayon * 0.9, rayon * 0.7], cotes=5, debut="rien", fin="rond")

    def fil(self, role, pts, rayon, cotes=4):
        self.tube(role, pts, [rayon] * len(pts), cotes=cotes, debut="rien", fin="rond")

    # ------------------------------------------------------------ outils communs de la refonte (couleur par face, gueule, plaques, oeil)
    @contextlib.contextmanager
    def tons(self, roles, selon=None, seuils=None):
        """Couleur PAR FACE : tout ce qui est construit dans le bloc est réparti en 3 rôles (donc 3 maillages par articulation).
        selon=None : d'après la normale de chaque face, roles = (haut, flanc, bas), seuils = (z_haut, z_bas) sur la normale
                     (défaut 0.45 et -0.25) : dos sombre, flanc moyen, ventre clair.
        selon=(x, y, z) : d'après la position le long de cet axe, de 0 à 1 sur la boite du bloc, roles = (début, milieu, fin),
                     seuils = (t1, t2) (défaut 0.4 et 0.75) : dégradé vers l'extrémité (patte, queue, oreille, aile).
        Les rôles passés aux primitives du bloc sont ignorés (mais doivent exister). Les rôles de `roles` doivent exister."""
        assert self._temp is None, "tons : blocs imbriqués interdits"
        for r in roles:
            assert r in self.roles, f"{self.id}: rôle inconnu {r}"
        self._temp = bmesh.new()
        try:
            yield self
        finally:
            temp, self._temp = self._temp, None
            bmesh.ops.recalc_face_normals(temp, faces=temp.faces)
            if selon is None:
                s0, s1 = seuils or (0.45, -0.25)
                valeur = lambda f: f.normal.z
                choix = lambda v: roles[0] if v > s0 else (roles[2] if v < s1 else roles[1])
            else:
                s0, s1 = seuils or (0.4, 0.75)
                axe = V(selon).normalized()
                proj = [vt.co.dot(axe) for vt in temp.verts] or [0.0]
                mn, mx = min(proj), max(proj)
                etendue = (mx - mn) or 1.0
                valeur = lambda f: (f.calc_center_median().dot(axe) - mn) / etendue
                choix = lambda v: roles[0] if v < s0 else (roles[1] if v < s1 else roles[2])
            cartes = {}
            for f in temp.faces:
                role = choix(valeur(f))
                cible = self._bm(role)
                carte = cartes.setdefault(role, {})
                nv = [carte.setdefault(vt.index, cible.verts.new(vt.co)) for vt in f.verts]
                try:
                    nf = cible.faces.new(nv)
                    nf.smooth = f.smooth
                except ValueError:
                    pass
            temp.free()

    def plaque(self, role, c, direction, normale=(0, 0, 1), longueur=0.5, largeur=0.4, epaisseur=0.12, inclinaison=0.25):
        """Plaque facettée en feuille (fourrure, écaille, plume, armure) : base large à l'arrière, pointe vers `direction`, arête en relief ;
        l'inclinaison relève l'arrière pour que les rangs se recouvrent comme des tuiles. `c` = centre de la base, posée sur la surface."""
        bm = self._bm(role)
        x = V(direction).normalized()
        z = V(normale) - x * V(normale).dot(x)
        z = z.normalized() if z.length > 1e-4 else V((0, 0, 1))
        y = z.cross(x)
        L, W, T = longueur, largeur, epaisseur
        lever = lambda a, b, h: V(c) + x * a + y * b + z * (h + inclinaison * L * (0.5 - a / L) * 0.4)   # pointe plus basse que la base
        pt = {"T": lever(L, 0, 0.0), "ML": lever(L * 0.5, -W * 0.5, 0.0), "MR": lever(L * 0.5, W * 0.5, 0.0),
              "BL": lever(0, -W * 0.32, 0.0), "BR": lever(0, W * 0.32, 0.0),
              "R": lever(L * 0.45, 0, T), "B": lever(L * 0.03, 0, T * 0.55), "O": lever(L * 0.5, 0, -T * 0.4)}
        v = {k: bm.verts.new(p) for k, p in pt.items()}
        faces = [("B", "BL", "ML", "R"), ("B", "R", "MR", "BR"), ("R", "ML", "T"), ("R", "T", "MR"), ("B", "BR", "BL"),
                 ("O", "ML", "BL"), ("O", "T", "ML"), ("O", "MR", "T"), ("O", "BR", "MR"), ("O", "BL", "BR")]
        for f in faces:
            try:
                bm.faces.new([v[k] for k in f]).smooth = False
            except ValueError:
                pass

    def rang_plaques(self, role, points, direction, normales=None, longueur=0.5, largeur=0.4, epaisseur=0.12, inclinaison=0.25, variation=0.0):
        """Un rang de plaques posées aux `points` (liste), toutes pointées vers `direction` (vecteur ou liste, un par point). Les rangs
        suivants se posent un peu en arrière et plus haut : appeler plusieurs fois en décalant `points`. `variation` : écart de taille (0 à 0,3)."""
        n = len(points)
        for i, p in enumerate(points):
            d = direction[i] if isinstance(direction, (list, tuple)) and len(direction) == n and isinstance(direction[0], (list, tuple, V)) else direction
            nm = normales[i] if normales is not None and isinstance(normales, (list, tuple)) and len(normales) == n and isinstance(normales[0], (list, tuple, V)) else (normales or (0, 0, 1))
            k = 1.0 + variation * (((i * 7) % 5) / 4.0 - 0.5) * 2
            self.plaque(role, p, d, nm, longueur * k, largeur * (1.0 + (k - 1.0) * 0.5), epaisseur, inclinaison)

    def oeil_expressif(self, c, r, regard, iris="oeil", contour="sombre", reflet="ivoire", arcade=None, colere=0.5, cote=1.0, pupille="fente"):
        """ABANDONNÉ (22/12) : utiliser sculpture_b.Sculpture.oeil. Gardé seulement pour le loup_gris et le crabe déjà acceptés.
        Grand oeil : cerne sombre, iris vif, pupille sombre (`pupille` = "fente", "ronde" ou None), UN petit reflet, paupière lourde qui fronce
        (colere : 0 = neutre, 1 = très furieux ; cote = +1 pour l'oeil gauche du monstre, +X, -1 pour le droit : la paupière descend vers le nez)
        et arcade optionnelle (rôle `arcade`). Tout est enfoncé dans le crâne : seul le front de l'iris dépasse."""
        c, d = V(c), V(regard).normalized()
        haut = V((0, 0, 1))
        lat = haut.cross(d).normalized()
        self.ell(contour, c, (r * 0.5, r * 1.12, r * 1.0), axe=d, haut=(0, 0, 1), u=8, v=5)                          # cerne sombre
        self.ell(iris, c + d * r * 0.2, (r * 0.4, r * 0.92, r * 0.84), axe=d, haut=(0, 0, 1), u=8, v=5)              # iris vif
        if pupille == "fente":
            self.ell(contour, c + d * r * 0.5, (r * 0.16, r * 0.2, r * 0.62), axe=d, u=6, v=4)
        elif pupille == "ronde":
            self.ell(contour, c + d * r * 0.5, (r * 0.16, r * 0.4, r * 0.4), axe=d, u=6, v=4)
        self.ell(reflet, c + d * r * 0.58 + haut * r * 0.3 + lat * r * 0.26, (r * 0.1, r * 0.17, r * 0.17), axe=d, u=5, v=3)    # reflet unique, petit
        # paupière lourde : calotte qui recouvre le haut de l'iris, penchée vers le nez
        if arcade:
            from mathutils import Matrix as _M
            inclin = _M.Rotation(cote * colere * 0.5, 3, d)
            h2 = inclin @ haut
            self.ell(arcade, c + h2 * r * 0.78 + d * r * 0.14, (r * 0.52, r * 1.28, r * 0.4), axe=d, haut=h2, u=8, v=4, plat=True)
            ext = c + h2 * r * 1.0 + lat * (cote * r * 1.1) + haut * r * 0.1
            nez = c + h2 * r * 0.9 - lat * (cote * r * 1.0) - haut * r * (0.1 + 0.4 * colere)
            self.tube(arcade, [ext, c + h2 * r * 1.0 + d * r * 0.1, nez], [(r * 0.24, r * 0.18), (r * 0.32, r * 0.22), (r * 0.22, r * 0.18)], cotes=4, debut="rond", fin="rond", plat=True)

    def gueule(self, charniere, longueur, largeur, haut_inf, ouverture=0.45, dents=7, dents_bas=6, dent=0.3, pente=0.0, roles=None,
               art_haut="Tete", art_bas="Machoire", langue=True, fuseau=0.72, precision=8):
        """ABANDONNÉ (22/12) : utiliser anatomie_b.gueule. Gardé seulement pour le loup_gris déjà accepté.
        Gueule ouverte, à appeler dans `with m.art("Tete")`.
        - `charniere` : au FOND DE LA JOUE (pas sous le menton) ; faire aussi m.pivot("Machoire", charniere). `ouverture` en radians, bornée à
          0,2..0,55 (12 à 31 degrés) : au-delà la mâchoire décroche. Défaut 0,45 (26 degrés).
        - La mâchoire inférieure est un solide qui SUIT LA MÊME LIGNE DE LÈVRE que le haut (même largeur, même courbe) ; son dessus est le plancher
          sombre de la gueule, la langue plate y repose au centre.
        - Gencives : fines bandes discrètes à l'intérieur de la lèvre. Dents de tailles variées plantées dans la bande, deux grands crocs devant.
        - `longueur`, `largeur` : lèvre du fond de la joue au bout du museau, demi-largeur au fond. `fuseau` : 0,72 = le bout fait 28 % de la largeur ;
          0,9 pour une tête de grenouille (bout très étroit). `haut_inf` : épaisseur de la mâchoire. `pente` : le museau descend (négatif) ou monte.
        - Le volume du museau (haut) est à faire par l'espèce, son bord inférieur au niveau de la ligne de lèvre (z de `charniere`) et au moins
          aussi large : un haut plus étroit que `largeur` laisse dépasser la lèvre.
        roles : dict(peau_bas=dessous de mâchoire, interieur=plancher/fond, gencive=, langue=, dent=)."""
        rl = {"peau_bas": "corps", "interieur": "sombre", "gencive": "bouche", "langue": "bouche", "dent": "ivoire"}
        rl.update(roles or {})
        ouverture = min(max(ouverture, 0.2), 0.55)
        H = V(charniere)
        npts = max(4, round(precision * self.finesse))
        ca, sa = math.cos(ouverture), math.sin(ouverture)

        def pos(p, ang=0.0):
            c_, s_ = math.cos(ang), math.sin(ang)
            return H + V((p[0], p[1] * c_ - p[2] * s_, p[1] * s_ + p[2] * c_))

        def contour(k=1.0, dz=0.0):
            """Ligne de lèvre en repère local (côté +X du fond au bout, puis côté -X), largeur multipliée par k, décalée de dz en hauteur."""
            demi = [(u, largeur * k * (1 - fuseau * u ** 1.5)) for u in [i / npts for i in range(npts + 1)]]
            res = []
            for sgn, seq in ((1, demi), (-1, list(reversed(demi)))):
                for u, w in seq:
                    res.append((sgn * w, -u * longueur, pente * u * longueur + dz))
            return res

        moitie = npts + 1
        gr = max(0.025, longueur * 0.016)                      # épaisseur d'une gencive : une bande fine
        motif = (0.45, 1.0, 0.62, 0.85, 0.52)                  # tailles variées des dents
        lev = lambda t: min(npts, max(0, int(t * npts)))
        # ---- haut : gencive fine à l'intérieur de la lèvre, dents plantées dedans
        gh = contour(0.9, -gr * 0.6)
        with self.art(art_haut):
            pts = [pos(p) for p in gh]
            self.tube(rl["gencive"], pts[:moitie], [gr] * moitie, cotes=4, debut="rond", fin="rond", plat=True)
            self.tube(rl["gencive"], pts[moitie:], [gr] * moitie, cotes=4, debut="rond", fin="rond", plat=True)
            for i in range(dents):
                t = 0.12 + 0.76 * (i + 0.5) / dents
                taille = dent * (0.4 + 0.6 * motif[i % 5]) * (0.7 + 0.5 * t)
                for lat in (0, moitie):
                    q = pts[lat + lev(t)]
                    self.cone(rl["dent"], q + V((0, 0, gr * 0.9)), q + V((0, -taille * 0.12, -taille)), gr * 1.35, cotes=3, plat=True, debut="plat")
            for lat in (0, moitie):                                  # les deux grands crocs, devant
                q = pts[lat + lev(0.93)]
                self.cone(rl["dent"], q + V((0, 0, gr * 1.2)), q + V((0, -dent * 0.35, -dent * 2.0)), gr * 1.9, cotes=4, plat=True, debut="plat")
        # ---- bas
        with self.art(art_bas):
            lev_l = contour(1.0)
            # intérieur : les deux joues et le fond (coin plein entre le haut et le bas, SANS plancher : le plancher est le dessus de la mâchoire)
            temp = self._bm(rl["interieur"])
            haut_p = [pos(p) + V((0, 0, -0.01)) for p in contour(0.97)]
            bas_p = [pos(p, ouverture) for p in contour(0.97)]
            pts_h = [temp.verts.new(p) for p in haut_p + bas_p] + [temp.verts.new(H + V((0, 0.1 * longueur, 0)))]
            res = bmesh.ops.convex_hull(temp, input=pts_h)
            bas_n = V((0, sa, -ca))
            sol = [fc for fc in temp.faces if fc.normal.dot(bas_n) > 0.9]
            if sol:
                bmesh.ops.delete(temp, geom=sol, context="FACES")
            for vt in pts_h:
                if vt.is_valid and not vt.link_faces:
                    temp.verts.remove(vt)
            for fc in temp.faces:
                fc.smooth = False
            # mâchoire : solide qui suit la ligne de lèvre (dessus = plancher de la gueule, côtés et dessous = peau)
            with self.tons((rl["interieur"], rl["peau_bas"], rl["peau_bas"]), seuils=(0.7, -0.7)):
                tb = self._bm("x")
                loc = contour(1.0)
                sous = []
                for k, dz, ky in ((0.93, -0.5 * haut_inf, 0.97), (0.55, -haut_inf, 0.9)):       # flanc bombé puis menton qui se resserre
                    sous += [(x * k, y * ky, z + dz) for (x, y, z) in contour(1.0)]
                vs = [tb.verts.new(pos(p, ouverture)) for p in loc + sous]
                bmesh.ops.convex_hull(tb, input=vs)
                for vt in vs:
                    if vt.is_valid and not vt.link_faces:
                        tb.verts.remove(vt)
                for fc in tb.faces:
                    fc.smooth = False
            # gencive basse (bande fine) et dents qui montent
            gb = contour(0.9, gr * 0.6)
            ptsb = [pos(p, ouverture) for p in gb]
            self.tube(rl["gencive"], ptsb[:moitie], [gr] * moitie, cotes=4, debut="rond", fin="rond", plat=True)
            self.tube(rl["gencive"], ptsb[moitie:], [gr] * moitie, cotes=4, debut="rond", fin="rond", plat=True)
            monte = V((0, -sa, ca))
            for i in range(dents_bas):
                t = 0.14 + 0.72 * (i + 0.5) / dents_bas
                taille = dent * 0.8 * (0.4 + 0.6 * motif[(i + 2) % 5]) * (0.7 + 0.5 * t)
                for lat in (0, moitie):
                    q = ptsb[lat + lev(t)]
                    self.cone(rl["dent"], q - monte * gr * 0.9, q + monte * taille + V((0, -taille * 0.1, 0)), gr * 1.3, cotes=3, plat=True, debut="plat")
            for lat in (0, moitie):
                q = ptsb[lat + lev(0.9)]
                self.cone(rl["dent"], q - monte * gr, q + monte * dent * 1.35, gr * 1.6, cotes=4, plat=True, debut="plat")
            # langue plate, posée au centre du plancher, qui reste dans la gueule
            if langue:
                tl = []
                for u in (0.14, 0.4, 0.66, 0.84):
                    tl.append(pos((0.0, -u * longueur, pente * u * longueur + gr * 1.0), ouverture))
                self.tube(rl["langue"], tl, [(largeur * 0.4, gr * 2.2), (largeur * 0.38 * (1 - fuseau * 0.4 ** 1.5), gr * 2.6), (largeur * 0.28, gr * 2.2), (largeur * 0.16, gr * 1.4)],
                          cotes=4, debut="rond", fin="rond", plat=True)

    # ------------------------------------------------------------ finition
    def compter_tris(self):
        return sum(len(f.verts) - 2 for bm in self.groupes.values() for f in bm.faces)

    def boite_englobante(self):
        mn, mx = V((1e9, 1e9, 1e9)), V((-1e9, -1e9, -1e9))
        for bm in self.groupes.values():
            for vt in bm.verts:
                for i in range(3):
                    mn[i] = min(mn[i], vt.co[i])
                    mx[i] = max(mx[i], vt.co[i])
        return mn, mx

    def normaliser(self):
        """Met à l'échelle (hauteur = taille), pose au sol, centre sur la verticale du centre de la boîte. Renvoie le facteur."""
        mn, mx = self.boite_englobante()
        k = self.taille / (mx.z - mn.z)
        centre = V(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, mn.z))
        for bm in self.groupes.values():
            for vt in bm.verts:
                vt.co = (vt.co - centre) * k
        for nom in self.pivots:
            self.pivots[nom] = (self.pivots[nom] - centre) * k
        self.pivots["Racine"] = V((0, 0, 0))     # contrat : Racine au sol, au centre de la boîte
        return k

    def _orienter_par_articulation(self):
        """Faces vers l'extérieur, tous rôles d'une articulation réunis : une coque coupée en deux rôles (tons) n'a plus de faces retournées
        à la frontière des couleurs (Roblox ne dessine pas les faces à l'envers)."""
        par_art = {}
        for (art, role), bm in self.groupes.items():
            par_art.setdefault(art, []).append(role)
        for art, roles in par_art.items():
            roles = sorted(roles)
            comb = bmesh.new()
            couche = comb.faces.layers.int.new("role")
            for ri, role in enumerate(roles):
                for f in self.groupes[(art, role)].faces:
                    try:
                        nf = comb.faces.new([comb.verts.new(v.co) for v in f.verts])
                        nf[couche] = ri
                    except ValueError:
                        pass
            bmesh.ops.remove_doubles(comb, verts=comb.verts, dist=1e-5)
            comb.faces.ensure_lookup_table()
            bmesh.ops.recalc_face_normals(comb, faces=list(comb.faces))
            for ri, role in enumerate(roles):
                neuf = bmesh.new()
                cache = {}
                for f in comb.faces:
                    if f[couche] != ri:
                        continue
                    vs = []
                    for v in f.verts:
                        if v.index not in cache:
                            cache[v.index] = neuf.verts.new(v.co)
                        vs.append(cache[v.index])
                    try:
                        neuf.faces.new(vs).smooth = False
                    except ValueError:
                        pass
                self.groupes[(art, role)].free()
                self.groupes[(art, role)] = neuf
            comb.free()

    def construire_objets(self, parent=None):
        """Crée les objets Blender `Monstre_<id>__<art>__<role>` (un par groupe), triangulés. Renvoie (racine, rapport)."""
        racine = bpy.data.objects.new(f"Monstre_{self.id}", None)
        bpy.context.scene.collection.objects.link(racine)
        rapport = {}
        self._orienter_par_articulation()
        for (art, role), bm in sorted(self.groupes.items()):
            bmesh.ops.triangulate(bm, faces=bm.faces)
            tris = len(bm.faces)
            nom = f"Monstre_{self.id}__{art}__{role}"
            mesh = bpy.data.meshes.new(nom)
            bm.to_mesh(mesh)
            mn = V((1e9, 1e9, 1e9))
            mx = V((-1e9, -1e9, -1e9))
            for vt in bm.verts:
                for i in range(3):
                    mn[i] = min(mn[i], vt.co[i])
                    mx[i] = max(mx[i], vt.co[i])
            bm.free()
            mesh.materials.append(materiau(f"{self.id}_{role}", self.roles[role]["rgb"]))
            obj = bpy.data.objects.new(nom, mesh)
            bpy.context.scene.collection.objects.link(obj)
            obj.parent = racine
            rapport[nom] = {"articulation": art, "role": role, "tris": tris,
                            "centre": [round(x, 4) for x in ((mn + mx) / 2)],
                            "taille": [round(x, 4) for x in (mx - mn)]}
        self.groupes = {}
        return racine, rapport


def srgb_lin(c):
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def materiau(nom, rgb):
    mat = bpy.data.materials.get(nom)
    if mat is None:
        mat = bpy.data.materials.new(nom)
        mat.use_nodes = True
        b = mat.node_tree.nodes["Principled BSDF"]
        b.inputs["Base Color"].default_value = (*[srgb_lin(v / 255) for v in rgb], 1)
        b.inputs["Roughness"].default_value = 0.8
        mat.diffuse_color = (*[srgb_lin(v / 255) for v in rgb], 1)   # couleur des vues Workbench
    return mat


def teinte(rgb, dl=0.0, ds=1.0, dh=0.0):
    """Éclaircit/assombrit (dl, en part de 255), multiplie la saturation (ds), décale la teinte (dh, tour entier = 1)."""
    import colorsys
    h, l, s = colorsys.rgb_to_hls(*[c / 255 for c in rgb])
    h = (h + dh) % 1.0
    l = min(1.0, max(0.0, l + dl))
    s = min(1.0, max(0.0, s * ds))
    return tuple(int(round(c * 255)) for c in colorsys.hls_to_rgb(h, l, s))
