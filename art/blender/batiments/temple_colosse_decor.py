"""Temple-Colosse : le décor posé, salle après salle, à partir du plan."""
from temple_colosse_meubles import *  # noqa: F401,F403
from temple_colosse_dehors import *  # noqa: F401,F403
import temple_colosse_plan as plan

M = plan.M


# ------------------------------------------------------------------ quelques pièces propres à un lieu

def pieces_de_lieu():
    k = meuble("graine", 16, "decor")
    k.met("Terre", tour([(13, 0), (11, 2.6), (6, 4), (.01, 4.4)], 14))
    k.met("Lueur", tour([(.01, 4), (3, 5.4), (4.4, 9), (2.6, 13), (.01, 15)], 10))
    k.met("Racine", [racine([(12 * math.cos(a), 12 * math.sin(a), 0), (7 * math.cos(a + .5), 7 * math.sin(a + .5), 7), (3 * math.cos(a + 1), 3 * math.sin(a + 1), 17)], 1.4, .3, 7, 4, i) for i, a in enumerate(np.arange(5) * TAU / 5)])
    k.lumiere((0, 0, 12), (190, 240, 170), 60, 2.4)
    k.col((0, 0, 3), (18, 18, 6))
    k = meuble("rotules", 16, "decor")
    g = alea("rotules")
    for x, y, z, r in ((-7, 0, 0, 7), (8, 2, 0, 6), (0, 1, 9, 5.4)):
        k.met("Bronze", tour([(.01, z), (r * .7, z + .5), (r, z + r * .6), (r * .7, z + r * 1.3), (.01, z + r * 1.4)], 14).place((x, y, 0)))
        k.met("Fer", cyl(r * .34, -r * 1.25, r * 1.25, 9).place(rx=math.pi / 2).place((x, y, z + r * .7)))
    k.col((0, 1, 6), (28, 14, 12))
    k = meuble("nid_racines", 0, "jungle")
    g = alea("nidr")
    for i in range(22):
        a = TAU * i / 22
        if i in (0, 11):
            continue
        k.met("Racine" if i % 4 else "Feuille", racine([((58 + g.uniform(-8, 8)) * math.cos(a + d), (58 + g.uniform(-8, 8)) * math.sin(a + d), z) for d, z in ((0, 1), (.2, 8 + g.uniform(0, 6)), (.45, 3))], 3, 2, 7, 4, i))
    k.met("Fleur", [touffe(g, 9, 9, 5, (40 * math.cos(a), 40 * math.sin(a), 1), (.3, 1.2), 3) for a in (1, 2.5, 4, 5.6)])
    k = meuble("eau_citerne", 0, "decor")
    k.met("Eau", pan_eau(-40, 40, -40, 40, 1.1))
    k = meuble("soufflet", 30, "decor")
    for i in range(6):
        e = 1 - .06 * i
        k.met("Tissu" if i % 2 == 0 else "Bois", bloc(-16 * e, 16 * e, -11 * e + i, 11 * e + i, i * 4.6, i * 4.6 + 4.4, 1.6))
    k.met("Bronze", [tube([(0, 6, 28), (0, 10, 36), (0, 20, 40)], 3, 9), bloc(-18, 18, -13, 13, -.2, 2, .6)])
    k.col((0, 0, 14), (32, 24, 28))
    k = meuble("foyer_froid", 0, "decor")                 # le cœur : plat, on combat dessus
    k.met("Sombre", [disque(46, .22, 48), disque(26, .3, 32)])
    k.met("Bronze", [disque(52, .26, 48, 46)] + [bloc(27, 45, -1.4, 1.4, .1, .45, .1).place(rz=a) for a in np.arange(16) * TAU / 16])
    k.met("Ambre", disque(9, .36, 20, 6.5))
    k = meuble("anneau_coeur", 0, "decor")                # suspendu : origine au centre de l'anneau
    k.met("Bronze", [m.place(rx=0) for m in anneau_brise(44, 33, 9, n=3, jeu=.22, pas=14)])
    k.met("Ambre", [m for m in anneau_brise(33, 30.6, 3, n=3, jeu=.3, pas=14)])
    for s in (-1, 1):
        k.met("Fer", tube([(s * 36, 0, 22), (s * 70, 0, 96)], 2.2, 7))
    k = meuble("racine_coeur", 0, "jungle")               # la racine géante du puits et la cascade qui la suit
    g = alea("coeur")
    n = 9
    pts = [(6 * math.sin(i * 1.7), 6 * math.cos(i * 1.3), i * 540 / n) for i in range(n + 1)]
    k.met("Racine", racine(pts, 17, 8, 12, 6, 7))
    for j in range(3):
        k.met("Racine", racine([((21 - i) * math.cos(i * .9 + j * 2.1), (21 - i) * math.sin(i * .9 + j * 2.1), i * 62) for i in range(9)], 5, 2.4, 8, 5, j))
    for z in range(30, 500, 46):
        a = z * .13
        k.met("Feuille" if z % 92 < 46 else "FeuilleB", touffe(g, 12, 17, 7, (16 * math.cos(a), 16 * math.sin(a), z), (-.2, .8), 3))
    for z in (0, 140, 280, 420):
        k.lumiere((34, -20, z + 40), (180, 232, 200), 60, 1.6)
    k = meuble("chute_coeur", 0, "decor")
    m = grille_maille(np.array([[(x + 2 * math.sin(z / 30 + x), -30 - 3 * math.cos(x / 5), z) for x in np.linspace(-9, 9, 5)] for z in np.linspace(0, 110, 8)]))
    k.met("Cascade", [m, Maille(m.V, [f[::-1] for f in m.F])])
    k = meuble("bloc_nimbe", 46, "decor")
    g = alea("nimbe")
    k.met("Roche", [bloc(-34, 30, -22, 22, 0, 26, 3), bloc(-28, 14, -16, 16, 25, 40, 2.5)])
    k.met("Claire", tube([(52 * math.cos(a) - 8, -30, 52 * math.sin(a) - 10) for a in np.linspace(.3, 2.2, 14)], 7, 8))
    k.met("Bronze", tube([(52 * math.cos(a) - 8, -37, 52 * math.sin(a) - 10) for a in np.linspace(.45, 2.05, 12)], 1.6, 6))
    k.met("Bois", [bloc(x - 1, x + 1, 23, 25, 0, 46, .3) for x in (-26, -4, 18)] + [bloc(-28, 20, 22, 28, z, z + 1.4, .3) for z in (20, 36)])
    k.col((-2, 0, 20), (64, 44, 40))


pieces_de_lieu()


# ------------------------------------------------------------------ placement

class Lieu:
    def __init__(self, cle, z, rect_, portes=(), piliers=(), interdits=(), graine=None):
        self.z, (self.x0, self.x1, self.y0, self.y1) = z, rect_
        self.pris = [(x, y, 34) for x, y in portes] + [(x, y, 13) for x, y in piliers] + list(interdits)
        self.pris += [(x, y, 14) for _, x, y, pz in bat.points if abs(pz - z) < 8 and self.x0 < x < self.x1 and self.y0 < y < self.y1]
        self.rng = alea("decor" + (graine or cle))

    def libre(self, x, y, r):
        if not (self.x0 + r * .7 <= x <= self.x1 - r * .7 and self.y0 + r * .7 <= y <= self.y1 - r * .7):
            return False
        return all(math.hypot(x - a, y - b) >= r * .85 + s for a, b, s in self.pris)

    def pose(self, nom, x, y, rot=0.0, e=1.0, dz=0.0, force=False):
        r = ENCOMBREMENT[nom] * e
        if not force and r and not self.libre(x, y, r):
            return False
        P(nom, x, y, self.z + dz, rot, e)
        if r and dz < 8:
            self.pris.append((x, y, r * .85))
        return True

    def centre(self, nom, dx=0.0, dy=0.0, rot=0.0, e=1.0, dz=0.0, force=False):
        return self.pose(nom, (self.x0 + self.x1) / 2 + dx, (self.y0 + self.y1) / 2 + dy, rot, e, dz, force)

    def semis(self, noms, n, degage=0.0, e=(1, 1), rots=(0, 90, 180, 270), marge=16, jeu=6.0):
        """n pièces au hasard, hors du cercle central de rayon `degage`."""
        cx, cy = (self.x0 + self.x1) / 2, (self.y0 + self.y1) / 2
        fait = 0
        for _ in range(n * 30):
            if fait >= n:
                break
            nom = noms[fait % len(noms)]
            s = self.rng.uniform(*e)
            r = ENCOMBREMENT[nom] * s
            x, y = self.rng.uniform(self.x0 + marge, self.x1 - marge), self.rng.uniform(self.y0 + marge, self.y1 - marge)
            if math.hypot(x - cx, y - cy) < degage or not self.libre(x, y, r + jeu):
                continue
            fait += self.pose(nom, x, y, self.rng.choice(rots), s, force=True)
        return fait

    def anneau(self, nom, n, R, a0=0.0, dx=0.0, dy=0.0, e=1.0, tourne=True):
        cx, cy = (self.x0 + self.x1) / 2 + dx, (self.y0 + self.y1) / 2 + dy
        for i in range(n):
            a = a0 + TAU * i / n
            self.pose(nom, cx + R * math.cos(a), cy + R * math.sin(a), math.degrees(a) - 90 if tourne else 0, e)

    def rangs(self, nom, nx, ny, pasx, pasy, rot=0.0, e=1.0, dx=0.0, dy=0.0):
        for i in range(nx):
            for j in range(ny):
                self.centre(nom, dx + (i - (nx - 1) / 2) * pasx, dy + (j - (ny - 1) / 2) * pasy, rot, e)


class Salle(Lieu):
    def __init__(self, cle):
        s = plan.SALLES[cle]
        self.s = s
        x0, x1, y0, y1 = plan.rectangle(cle)
        self.faces, portes = [], []
        for (axe, li, k), _, _, rot in plan.bords(s):
            x, y = ((k * M + 40, li * M) if axe == "y" else (li * M, k * M + 40))
            if plan.OUVERTURES.get((s["z"], axe, li, k)):
                portes.append((x, y))
            else:
                self.faces.append((x, y, rot))
        i0, i1, j0, j1 = s["cases"]
        q = s["piliers"]
        piliers = [(i * M, j * M) for i in range(i0 + q, i1, q) for j in range(j0 + q, j1, q)] if q else []
        interdits = [(i * M + (20 if i >= 0 else 60), j * M + y, 30) for i, j in s["trous"] for y in (20, 60)]
        if cle in ("pied", "galerie"):
            interdits.append((0, 480, 104))
        if cle in ("noire", "vannes", "pied", "galerie"):   # pieds et têtes d'escaliers
            interdits += [(sx * 180, y, 26) for sx in (-1, 1) for y in range(310, 660, 40)]
        super().__init__(cle, s["z"], (x0 + 7, x1 - 7, y0 + 7, y1 - 7), portes, piliers, interdits)

    def mur(self, noms, pas=1, decal=0, e=1.0, dz=0.0, ecart=None):
        """Une pièce par travée pleine (une sur `pas`), dos au mur."""
        noms = [noms] if isinstance(noms, str) else noms
        n = 0
        for i, (x, y, rot) in enumerate(self.faces):
            if i % pas != decal % pas:
                continue
            nom = noms[n % len(noms)]
            r = ENCOMBREMENT[nom] * e
            d = ecart if ecart is not None else 6 + min(r, 26) * .75 + 2
            fx, fy = math.sin(math.radians(rot)), -math.cos(math.radians(rot))     # vers l'intérieur
            n += self.pose(nom, x + fx * d, y + fy * d, rot, e, dz, force=not r or dz >= 8)

    def haut(self, nom, n=1, pasx=80.0, pasy=80.0, ny=1, z=None, e=1.0):
        """Pendu au plafond."""
        for i in range(n):
            for j in range(ny):
                self.centre(nom, (i - (n - 1) / 2) * pasx, (j - (ny - 1) / 2) * pasy, 0, e, self.s["h"] - 7 if z is None else z, force=True)


def salles():
    S = Salle
    s = S("vestibule")
    for x in (-128, 128):
        for y in (206, 282):
            s.pose("gardien_grand", x, y, 90 if x < 0 else 270, .82, force=True)
    s.pose("socle_vide", 198, 282, 0, 1.0, force=True)
    for x in (-60, 60):
        for y in (190, 240, 295):
            s.pose("brasero", x, y, 0, 1.3)
    s.mur("banniere", 1, 0, 1.6, 70, ecart=7.4)
    s.haut("lustre", 3, 150, e=1.5)
    s = S("promesse")
    s.pose("gardien", -372, 420, 270 + 180, 1.5, force=True)
    s.pose("main_ouverte", -360, 300, 90, 1.4)
    s.anneau("brasero", 6, 50)
    s.mur(["banniere"], 2, 0, 1.6, 66, ecart=7.4)
    s.haut("lustre", 1, e=1.3)
    s.semis(["socle_outil", "jarres", "gravats"], 8, 50)
    s = S("petit")
    s.centre("traineau", 20, 0)
    s.centre("gardien", 20, 0, 90, .55, 9, True)
    s.centre("brasero", -45, -20, e=1.4)
    s.mur(["etabli", "ratelier", "casiers", "etabli", "ratelier"])
    s.semis(["jouets", "bloc_taille", "enclume", "caisses", "jouets"], 16, 70)
    s.mur(["banniere"], 3, 1, 1.4, 62, ecart=7.4)
    s = S("galerie")
    s.anneau("brasero", 8, 136, math.pi / 8, e=1.6)
    for dx in (-110, 110):
        for dy in (-100, 100):
            s.centre("gardien", dx, dy, 90 if dx < 0 else 270, 1.2)
    s.mur(["casiers", "socle_outil", "jarres", "etabli"])
    s.mur("banniere", 2, 0, 2.0, 78, ecart=7.4)
    s.semis(["caisses", "jarres", "gravats", "plantes"], 18, 150)
    s = S("chapelle")
    for x in (-150, -105, -60, 60, 105, 150):
        for y in (-70, 10):
            s.centre("socle_outil", x, y, e=1.3)
    s.centre("socle_vide", 0, 62, e=1.1)
    for y in (-90, -30, 30):
        for x in (-28, 28):
            s.centre("brasero", x, y)
    s.mur(["ratelier", "marteau_geant", "ratelier", "casiers"])
    s.mur("banniere", 2, 1, 1.8, 72, ecart=7.4)
    s.haut("lustre", 3, 140, e=1.4)
    s = S("maitres")
    s.centre("table_ronde", e=1.6)
    s.anneau("brasero", 4, 66, math.pi / 4)
    s.mur(["casiers", "etabli", "casiers", "lutrin"])
    s.mur(["masque_0", "masque_1", "masque_2"], 1, 0, 1.3, 34, ecart=8)
    s.haut("lustre", 1, e=1.6)
    s.semis(["banc_geant", "coffre", "jarres", "lutrin", "caisses"], 12, 80)
    s = S("gabarits")
    s.mur("casiers", e=1.35)
    s.rangs("casiers", 3, 1, 70, 0, dy=40)
    s.rangs("casiers", 3, 1, 70, 0, rot=180, dy=28)
    s.rangs("lutrin", 4, 1, 50, 0, dy=-40, e=1.2)
    s.semis(["etabli", "caisses", "lutrin", "coffre"], 14, 30)
    s.haut("lustre", 2, 130)
    s = S("refectoire")
    s.rangs("table_longue", 3, 2, 76, 52)
    s.rangs("banc_geant", 1, 1, 0, 0, dy=82)
    s.centre("foyer", 0, -88, e=1.5)
    s.mur(["jarres", "etabli", "caisses", "jarres"])
    s.haut("lustre", 3, 90)
    s.semis(["jarres", "caisses", "coffre"], 10, 80)
    s = S("dortoir")
    s.mur(["lit", "lit", "coffre", "lit"], ecart=16)
    s.rangs("lit", 6, 2, 34, 70, e=1.0)
    s.semis(["jouets", "coffre", "jarres", "jouets", "lutrin"], 18, 20)
    s.haut("lustre", 2, 110)
    s = S("genou")
    s.mur(["racines_mur", "etabli", "gravats"])
    s.semis(["etabli", "bloc_taille", "gravats", "plantes", "plantes"], 14)

    # --- niveau bas du donjon
    s = S("contrepoids")
    for dx in (-130, 0, 130):
        s.centre("cadre_levage", dx, 25, e=1.0)
    s.mur(["engrenage", "tuyaux", "engrenage", "vanne"])
    s.semis(["caisses", "gravats", "lingots"], 16, 40)
    s.haut("palan", 4, 90, z=49, e=.9)
    s = S("moules")
    s.semis(["moule"], 9, 55, (.9, 1.1), jeu=8)
    s.mur(["etabli", "ratelier", "casiers"])
    s.semis(["caisses", "gravats", "jarres"], 8, 60)
    s = S("fonderie")
    s.mur(["tuyaux", "creuset", "lingots", "tuyaux"])
    s.semis(["creuset_renverse", "creuset", "lingots", "moule"], 14, 62)
    s.haut("palan", 3, 80, z=49, e=.8)
    s = S("chaines")
    s.haut("palan", 4, 70, 70, 2, 49)
    s.semis(["cadre_levage", "caisses", "gravats", "engrenage"], 12, 62)
    s.mur(["engrenage", "ratelier", "gravats"])
    s = S("foyer")
    s.centre("foyer", e=1.4)
    s.anneau("banc_geant", 4, 34, math.pi / 4, e=.7)
    s.rangs("table_longue", 2, 1, 100, 0, dy=50)
    s.mur(["lit", "jarres", "ratelier", "caisses"])
    s.mur("banniere", 3, 1, 1.0, 40, ecart=7.4)
    s.semis(["jarres", "coffre", "caisses"], 8, 50)
    s = S("graine")
    s.centre("graine", e=1.6)
    s.anneau("champignons", 6, 44)
    s.mur(["racines_mur", "plantes"])
    s.semis(["plantes", "champignons", "gravats"], 16, 52)
    s.haut("lianes", 2, 100, z=48)
    s = S("enclume")
    s.centre("enclume_geante", e=1.15)
    s.anneau("brasero", 6, 56)
    s.mur(["ratelier", "marteau_geant", "etabli"])
    s.semis(["enclume", "lingots", "caisses"], 10, 70)
    s = S("halle")
    s.anneau("enclume", 8, 90, math.pi / 8, e=1.2)
    s.mur(["ratelier", "marteau_geant", "etabli", "creuset"])
    s.semis(["enclume", "lingots", "caisses", "gravats"], 20, 110)
    s = S("alliages")
    s.mur(["lingots", "coffre", "casiers"])
    s.rangs("lingots", 4, 2, 30, 36)
    s.semis(["coffre", "caisses", "lingots"], 12, 20)
    s = S("serments")
    s.centre("table_ronde")
    s.anneau("main_serment", 6, 44)
    s.anneau("brasero", 4, 66, math.pi / 4)
    s.mur(["socle_outil", "casiers"], 1)
    s.mur("banniere", 2, 0, 1.1, 42, ecart=7.4)
    s = S("pied")
    s.mur(["tuyaux", "vanne", "gravats", "tuyaux", "plantes"])
    s.semis(["champignons", "gravats", "caisses", "plantes", "colonne_brisee"], 30, 130)

    # --- citernes
    for cle, liste, n, mur in (("noire", ["champignons", "colonne_brisee", "champignons", "gravats"], 44, ["champignons", "racines_mur", "gravats"]),
                               ("vannes", ["engrenage", "champignons", "gravats", "colonne_brisee"], 30, ["vanne", "tuyaux", "vanne", "engrenage"])):
        s = S(cle)
        s.mur(mur)
        s.semis(liste, n, 60, (.9, 1.4))
        i0, i1, j0, j1 = s.s["cases"]
        for i in range(i0, i1):
            for j in range(j0, j1):
                P("eau_citerne", i * M + 40, j * M + 40, s.z)
    s = S("seuil")
    s.anneau("socle_outil", 10, 90)
    s.anneau("brasero", 4, 46)
    s.mur(["masque_0", "masque_2"], 1, 0, 1.5, 26, ecart=8)
    s.mur(["jarres", "socle_outil"], 2)
    s.semis(["champignons", "jarres"], 8, 100)

    # --- chemin de ronde
    for cle in ("ronde_o", "ronde_e", "ronde_n"):
        s = S(cle)
        s.mur(["racines_mur", "brasero", "plantes"], 2)
        s.semis(["plantes", "gravats", "colonne_brisee", "plantes"], 30, 0, marge=12)

    # --- aile 3
    s = S("mains")
    for i, (dx, dy) in enumerate(((-170, -120), (-40, -130), (110, -110), (-180, 30), (150, 40), (-90, 120), (60, 130), (200, 130), (210, -50))):
        s.centre(("main_ouverte", "main_poing", "main_index")[i % 3], dx, dy, (i * 67) % 360, 1.3 + .25 * (i % 3))
    s.mur(["doigts_ratelier", "etabli", "bloc_taille", "racines_mur"])
    s.semis(["gravats", "bloc_taille", "plantes", "traineau"], 26, 90)
    s.haut("lianes", 3, 150, 150, 2, 104)
    s = S("doigts")
    s.mur("doigts_ratelier")
    s.rangs("doigts_ratelier", 4, 3, 62, 80)
    s.semis(["bloc_taille", "caisses", "gravats", "etabli"], 16, 0)
    s = S("polissage")
    s.centre("meule", e=1.7)
    for dx in (-70, 70):
        s.centre("bassin_trempe", dx, -90, e=.9)
    s.mur(["etabli", "vanne", "tuyaux"])
    s.semis(["main_index", "gravats", "caisses", "jarres"], 14, 70)

    # --- aile 4
    s = S("visages")
    for i in range(12):
        s.centre(f"visage_{i % 3}", -90 + 180 * (i % 2), -300 + (i // 2) * 118, 90 if i % 2 == 0 else 270, 1.8 + .5 * (i % 3 == 0))
    s.mur(["banniere"], 3, 0, 2.0, 70, ecart=7.4)
    s.mur(["socle_outil", "bloc_taille", "racines_mur"], 2)
    s.semis(["gravats", "plantes", "colonne_brisee", "jarres"], 30, 60)
    s.haut("lianes", 2, 140, 200, 3, 104)
    s = S("masques")
    s.mur(["masque_0", "masque_1", "masque_2"], 1, 0, 1.4, 20, ecart=8)
    s.mur(["masque_2", "masque_0", "masque_1"], 1, 0, 1.0, 40, ecart=8)
    for dx, dy in ((-50, -80), (50, -80), (-50, 80), (50, 80)):
        s.centre("visage_1", dx, dy, 90 if dx < 0 else 270)
    s.semis(["etabli", "lutrin", "caisses", "jarres"], 14, 20)
    s.centre("socle_vide")
    s = S("voix")
    s.mur(["tuyaux", "visage_2", "tuyaux", "racines_mur"])
    s.anneau("visage_2", 5, 74, e=1.3)
    s.semis(["gravats", "plantes", "champignons", "colonne_brisee"], 24, 90)
    s.haut("lianes", 2, 90, z=57)

    # --- aile 5
    s = S("soleil")
    s.centre("cadran", force=True)
    s.anneau("miroir", 8, 130, math.pi / 8, e=1.2)
    s.mur(["colonne_brisee", "brasero", "plantes"], 1)
    s.semis(["colonne_brisee", "plantes", "gravats"], 24, 150)
    s = S("zenith")
    s.rangs("miroir", 5, 1, 92, 0, dy=20, rot=20, e=1.2)
    s.mur(["brasero", "caisses", "miroir"])
    s.semis(["etabli", "gravats", "lingots", "plantes"], 18, 0)

    # --- aile 6
    s = S("inacheves")
    for i, (dx, dy) in enumerate(((-170, -150), (10, -170), (185, -130), (-180, 100), (0, 150), (180, 120))):
        s.centre(f"inacheve_{i % 2}", dx, dy, (15, 0, 345, 20, 0, 340)[i], 1.0 + .1 * (i % 3))
    s.mur(["grue", "bloc_taille", "racines_mur"], 2)
    s.semis(["bloc_taille", "traineau", "gravats", "etabli"], 30, 80)
    s.haut("lianes", 3, 150, 200, 2, 144)
    s = S("ebauches")
    for i, (dx, dy) in enumerate(((x, y) for x in (-75, 0, 75) for y in (-60, 20, 80))):
        s.centre("gardien", dx, dy, 0, .35 + .05 * (i % 4))
    s.mur(["etabli", "casiers", "jarres"])
    s.semis(["bloc_taille", "jarres"], 6, 0)
    s = S("genoux")
    s.semis(["rotules", "engrenage", "rotules"], 18, 60, (.9, 1.3))
    s.mur(["rotules", "tuyaux", "engrenage"])
    s.haut("palan", 3, 90, z=63)

    # --- aile 2
    s = S("serre")
    s.semis(["jarre_geante", "plantes", "colonne_brisee", "plantes", "champignons"], 60, 70, (.8, 1.2))
    s.mur(["racines_mur", "plantes", "jarres"])
    s.haut("lianes", 4, 110, 110, 4, 108)
    s = S("nid")
    s.centre("nid_racines", e=1.3, force=True)
    s.mur(["racines_mur", "jarres"])
    s.semis(["plantes", "champignons", "gravats"], 24, 95)
    s = S("pots")
    s.rangs("jarre_geante", 7, 2, 96, 120, e=1.2)
    s.mur(["jarres", "racines_mur", "plantes"], 2)
    s.semis(["jarres", "plantes", "gravats"], 36, 0)

    # --- aile 1
    s = S("bassins")
    s.rangs("bassin_trempe", 3, 2, 140, 170, e=1.5)
    s.mur(["grue", "lingots", "racines_mur", "creuset"], 2)
    s.semis(["caisses", "plantes", "gravats", "creuset", "lingots"], 26, 0)
    s = S("vapeurs")
    s.rangs("grille_vapeur", 3, 5, 60, 80)
    s.mur(["tuyaux", "vanne", "tuyaux", "engrenage"])
    s.semis(["creuset", "caisses", "gravats"], 16, 60)
    s = S("trempeurs")
    for dx in (-250, -90, 90, 250):
        s.centre("grue", dx, 40, 180, 1.1)
    s.centre("jambe_bronze", 90, 68, dz=56, force=True)
    s.mur(["creuset", "lingots", "caisses", "jarres"])
    s.semis(["creuset", "caisses", "traineau", "plantes"], 24, 0)

    # --- aile 7
    s = S("taille")
    s.semis(["bloc_taille", "traineau", "gravats", "bloc_taille", "grue", "plantes"], 60, 75, (1.0, 1.7))
    s.mur(["bloc_taille", "racines_mur"], 2)
    s = S("bloc")
    s.centre("bloc_nimbe", 0, 40, e=1.5)
    for dx in (-200, 200):
        s.centre("grue", dx, 40, 180 + dx / 8, 1.5)
    s.semis(["bloc_taille", "traineau", "gravats", "plantes"], 40, 110, (1.0, 1.4))
    s = S("gradins")
    s.semis(["traineau", "bloc_taille", "gravats", "traineau", "plantes", "colonne_brisee"], 60, 75, (1.0, 1.5))
    s.mur(["bloc_taille", "racines_mur"], 2)


def sur_coque(cle, nom, angles, z, retrait, e=1.0, dz=0.0):
    """Contre la paroi d'une salle du corps, face vers l'intérieur."""
    co = COQUES[cle]
    for a in angles:
        t = rad(a)
        x, y, _ = co.p(t, z, retrait)
        P(nom, x, y, z + dz, a - 90, e)


def lieux():
    # --- la Forge éteinte : le boss, abris et repères
    z = plan.FORGE
    P("foyer_froid", -40, 420, z)
    P("anneau_coeur", -40, 420, z + 120, 0)
    for i, a in enumerate((150, 195, 240, 285, 330, 20)):
        x, y = -40 + 98 * math.cos(rad(a)), 420 + 92 * math.sin(rad(a))
        P("enclume_geante" if i % 2 == 0 else "colonne_brisee", x, y, z, a + 90, .75 if i % 2 == 0 else 1.5)
    sur_coque("torse", "brasero", (60, 120, 150, 195, 245, 275, 305), z, 16, 2.0)
    sur_coque("torse", "marteau_geant", (262, 290), z, 34, 1.3)
    sur_coque("torse", "creuset", (130, 215), z, 24, 2.0)
    sur_coque("torse", "brasero", range(20, 340, 40), plan.COTES, 12, 1.2)
    sur_coque("torse", "banniere", (80, 100, 250, 270, 290), plan.COTES, 4, 2.0, 62)
    for a in (40, 130, 320):
        P("palan", -40 + 70 * math.cos(rad(a)), 420 + 70 * math.sin(rad(a)), 775, a, 1.6)
    # --- Puits des Racines : la racine géante et la cascade
    P("racine_coeur", 0, 480, plan.NOBLE)
    for i in range(5):
        P("chute_coeur", 0, 480, plan.NOBLE + i * 108)
    P("chute_coeur", 0, 480, plan.BAS, 0, .55)
    for i in range(8):
        a = i * TAU / 8
        P("champignons", 44 * math.cos(a), 480 + 44 * math.sin(a), plan.BAS, i * 45)
    # --- Carrefour des Épaules : les deux miroirs
    z = plan.EPAULES
    P("miroir", -180, 380, z, 250, 2.0)
    P("miroir", 70, 340, z, 110, 2.0)
    sur_coque("epaules", "brasero", (30, 90, 150, 215, 270, 330), z, 20, 1.6)
    sur_coque("epaules", "casiers", (80, 100, 260), z, 16, 1.4)
    sur_coque("epaules", "engrenage", (20, 160), z, 18, 1.3)
    # --- la Gorge : les tuyaux de voix
    for a in range(0, 360, 45):
        if a not in (180,):
            P("tuyaux", COU[0] + 80 * math.cos(rad(a + 22)), COU[1] + 80 * math.sin(rad(a + 22)), plan.GORGE, a + 22 - 90, .5) if a in (135, 90) else None
    # --- Salle du Regard
    z = plan.TETE
    sur_coque("tete", "engrenage", (10, 170), z, 18, 1.4)
    sur_coque("tete", "brasero", (20, 60, 120, 160, 200, 340), z, 14, 1.5)
    sur_coque("tete", "casiers", (90, 120), z, 14, 1.2)
    sur_coque("tete", "masque_1", (200, 340), z, 4, 2.0, 40)
    for x, y in ((-120, 300), (-30, 300)):
        P("visage_0", x, y, z, 180, .8)
    P("cadran", -74, 300, z + .1, 0, .34)
    # --- Sous la Couronne : l'atelier du visage
    z = plan.COURONNE
    sur_coque("tete", "etabli", (90, 160), z, 16)
    sur_coque("tete", "visage_1", (125,), z, 18, .9)
    sur_coque("tete", "lutrin", (145, 185), z, 14)
    sur_coque("tete", "masque_0", (105, 205), z, 5, 1.2, 16)
    sur_coque("tete", "brasero", (215,), z, 14)
    # --- chambres du puits
    for cle, noms in (("rein_o", ("engrenage", "tuyaux", "vanne")), ("rein_e", ("foyer", "banc_geant", "jarres")), ("cordages", ("cadre_levage", "palan", "engrenage")),
                      ("soufflet_e", ("soufflet", "tuyaux", "creuset")), ("soufflet_o", ("soufflet", "coffre", "lingots"))):
        _, z, h = CHAMBRES[cle]
        co = COQUES[cle]
        sg = -1 if CHAMBRES[cle][0] == 6 else 1
        x, y = co.axe(z)
        x0, x1 = sorted((sg * 112, x + sg * (co.r(0 if sg > 0 else math.pi, z) - 9)))
        L = Lieu(cle, z, (x0, x1, y - 60, y + 60), portes=[(sg * 100, 480)])
        if noms[1] == "palan":
            for dy in (-30, 20):
                L.centre("palan", 0, dy, 90, 1.3, h - 6, True)
            L.semis(["cadre_levage", "engrenage", "caisses"], 4, 0, (.6, .8), (0, 90, 270), 6, 0)
        else:
            L.semis([noms[0]], 1, 0, (.8, .9), (90 if sg > 0 else 270,), 8, 0)
            L.semis([noms[1], noms[2], "brasero", "caisses", noms[2]], 9, 0, (.75, 1), (0, 90, 180, 270), 6, 0)
    # --- Salle du Poignet, paume, allée des veilleurs, jardin de l'épaule
    for dx, dy, nom in ((-30, 30, "engrenage"), (30, 30, "engrenage"), (-34, -20, "caisses"), (34, -24, "tuyaux")):
        P(nom, -200 + dx, -120 + dy, 60, 180 if nom == "engrenage" else 0, .8)
    for x, y in ((-105, -340), (20, -330), (-100, -420), (10, -425)):
        P("brasero", x, y, 90, 0, 1.6)
    for i in range(12):
        s, q = (-1) ** i, i // 2
        x, y = s * 116, -1160 + q * 76
        if i in (3, 6, 10):
            P("gardien_tombe", x + s * 16, y, 0, 40 * s, 1.1)
            P("gravats", x, y + 24, 0, i * 40, 1.3)
        else:
            P("gardien", x, y, 0, 90 if s < 0 else 270, 1.35)
        P("plantes", x - s * 16, y + 22, 0, i * 50, 1.2)
    for a in (20, 100, 170, 250, 320):
        P("plantes", 350 + 90 * math.cos(rad(a)), 390 + 80 * math.sin(rad(a)), plan.JARDIN, a, 1.4)
    for x, y, a in ((290, 320, 0), (420, 360, 90)):
        P("banc_geant", x, y, plan.JARDIN, a, .6)


def eclairer():
    """Toute salle couverte et tout lieu clos du corps reçoit au moins une lampe."""
    def eclaire(x0, x1, y0, y1, z0, z1):
        return any(x0 <= x <= x1 and y0 <= y <= y1 and z0 - 8 <= z < z1 and bat.kits[n].lumieres for n, x, y, z, *_ in bat.placements)
    for cle, s in plan.SALLES.items():
        x0, x1, y0, y1 = plan.rectangle(cle)
        if not s["ouvert"] and not eclaire(x0, x1, y0, y1, s["z"], s["z"] + s["h"] + 1):
            Salle(cle).haut("lustre", 2, (x1 - x0) / 2.4)
    for a in (-1, 1):                                        # les yeux, la gorge, les galeries hautes
        P("lustre", -74 + a * 55, 290, plan.TETE + 74)
        P("lustre", COU[0] + a * 45, COU[1], plan.GORGE + 40)
        P("lustre", -40 + a * 110, 420, plan.COTES + 70)


def meubler():
    salles()
    lieux()
    eclairer()
