"""Cruxmont prête à poser : reprend docs/plans_villes/cruxmont/plan.json (tools/carte/cruxmont_plan.py), assied chaque
bâtiment sur le terrain figé (rien n'est creusé), ajoute rues pavées, rails, mine, ascenseur, mobilier, lanternes, arbres
et repères, contrôle tout, dessine et écrit la pose. Mêmes règles que tools/carte/cantelame_ville.py, qu'il réemploie.

    python3 tools/carte/cruxmont_ville.py      environ 5 min ; demande lune, numpy, scipy, matplotlib, shapely
"""
import json
import math
import pathlib
import re
import sys

import numpy as np
from scipy import ndimage as ndi

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))
import brechemoulin_ville as bm
import cantelame_ville as C
import cruxmont_plan as P
import croquevase_ville as cq
import importer_modeles as imp

R = imp.RACINE
DOSSIER = R / "docs/plans_villes/cruxmont"
IMAGE = R / "art/preview/carte/cruxmont_plan.png"
X0, X1, Z0, Z1 = P.X0, P.X1, P.Z0, P.Z1
C.X0, C.X1, C.Z0, C.Z1 = X0, X1, Z0, Z1
cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
PLAFOND = 500_000
TRONC = C.TRONC
C.DOMAINES.update({
    **{n: "braise_cruxmont" for n in ("rail_droit", "wagonnet_vide", "wagonnet_plein", "wagonnet_renverse", "rail_butoir")},
    **{n: "coniferes" for n in ("pin_sylvestre_droit", "pin_sylvestre_tordu", "cedre_jeune", "conifere_mort")},
    **{n: "rochers_regions" for n in ("falaise_granit", "falaise_granit_b", "rocher_granit_amas", "rocher_granit_bloc")},
    **{n: "mobilier_ville" for n in ("tas_de_bois", "charrette", "tonneaux_caisses", "etal_poteries")},
})
cq.domaine_de = lambda nom: C.DOMAINES.get(nom, "braise_cruxmont")
C.REMPLACANTS = ("cruxmont_maison_echelles", "cruxmont_maison_chevalement")
C.PORTES_DE_VILLE = ()
ij, cases_rect, bloc = cq.ij, cq.cases_rect, cq.bloc
# Halle ouverte et gueule de mine : on y entre par le bord de leur façade.
ENTREES = {"brasillon_halle_enclumes": [(0.0, 28.0, 0.0, 1.0, 1.0)], "cruxmont_bouche_mine": [(0.0, 19.0, 0.0, 1.0, 0.0)]}
completer_de_base = C.completer_fiche


def completer_fiche(nom):
    """Les manifestes de Cruxmont écrivent « porte » avec « pos » : les autres outils attendent « position »."""
    deja = "entrees" in cq.FICHES.get(nom, {})
    f = completer_de_base(nom)
    if not deja:
        d, m = f["maillages"][0]
        portes = []
        for q in m.get("porte") or []:
            x, y, z = q["pos"]
            if z > 2.5 and nom == "cruxmont_maison_echelles":  # étages atteints par des échelles : pas des portes de rue
                continue
            a = math.radians(q.get("rz", 0))
            portes.append((x, -y, math.sin(a), math.cos(a), z if z > 2.5 else min(z, 1.0)))
        f["portes"] = ENTREES.get(nom, portes or f["portes"])
        f["entrees"] = True
    return f


C.completer_fiche = completer_fiche


# ---------------------------------------------------------------------------------------- décor
def poser_objet(nom, x, z, lacet, sol, n, enfonce=0.3, y=None):
    completer_fiche(nom)
    f = cq.FICHES[nom]
    r = bm.rect_local(x, z, lacet, *f["emprise"])
    if y is None:
        y = round(float(sol[cases_rect(r)].min()) - enfonce, 1)
    return {"nom": nom, "x": x, "z": z, "lacet": lacet % 360, "y": y, "rect": r, "cle": f"crx_{n}"}


def rails(sol, axe):
    """Voie de mine couchée sur la pente, avec trois wagonnets. Renvoie [(nom, x, y, z, lacet, pente en degrés)]."""
    pts = cq.densifier(axe, 1.0)
    voie, wagons = [], []
    s = 0
    while s + 23 < len(pts):
        a, b = pts[s], pts[s + 23]
        ha, hb = float(sol[ij(*a)]), float(sol[ij(*b)])
        c = (a + b) / 2
        lacet = math.degrees(math.atan2(b[0] - a[0], b[1] - a[1]))
        pente = -math.degrees(math.atan2(hb - ha, 23))
        y = max((ha + hb) / 2, float(sol[ij(*c)])) + 0.05
        voie.append(("rail_droit", float(c[0]), round(y, 2), float(c[1]), lacet, pente))
        if len(voie) in (3, 7, 11):
            nom = ("wagonnet_plein", "wagonnet_vide", "wagonnet_plein")[len(wagons)]
            wagons.append((nom, float(c[0]), round(y + 0.9, 2), float(c[1]), lacet, pente))
        s += 24
    return voie, wagons


def mobilier(plan, sol, eau, interdit, poses):
    meubles, sans = [], []

    def mettre(nom, x, z, lacet, cle, **k):
        m = C.poser_meuble(nom, x, z, lacet, sol, eau, interdit, cle, **k)
        if m:
            m["cle"] = f"crx_{cle}"
            meubles.append(m)
        else:
            sans.append((nom, x, z))

    for k, q in enumerate(q for q in plan["points"] if q["genre"] == "lumiere"):
        mettre("lampadaire_pierre_fer", q["x"], q["z"], 0, f"lampe_{k}", marge=0.2)
    for k, (nom, x, z) in enumerate((("etal_poteries", 16726, -4808), ("etal_fruits", 16716, -4790),
                                     ("banc_pierre", 16656, -4810), ("banc_pierre", 16690, -4884),
                                     ("panneau_affichage", 16744, -4836), ("puits_couvert", 16662, -4864),
                                     ("abreuvoir", 16748, -4910), ("charrette", 16735, -4915))):
        mettre(nom, x, z, math.degrees(math.atan2(16690 - x, -4835 - z)), f"place_{k}", rayon=16, marge=1.0)
    # Autour des lieux de travail et derrière les maisons : caisses, bois, rochers.
    for p in poses:
        if p.nom == "cruxmont_fonderie_oda" or p.nom == "cruxmont_bouche_mine":
            for k, nom in enumerate(("tonneaux_caisses", "tas_de_bois", "charrette", "rocher_granit_amas",
                                     "rocher_granit_bloc")):
                a = p.emprise
                q = a.c + (a.a + 6 + 3 * k) * a.u * (1 if k % 2 else -1) + (k * 7 - 14) * a.v
                mettre(nom, float(q[0]), float(q[1]), 40 * k, f"travail_{p.n}_{k}", rayon=20, marge=1.0)
        elif p.n % 3 == 0:
            a = p.emprise
            nom = ("tonneaux_caisses", "tas_de_bois")[p.n % 2]
            q = a.c + (a.a + 5) * a.u
            mettre(nom, float(q[0]), float(q[1]), p.lacet, f"cour_{p.n}", rayon=6, marge=0.8)
    return meubles, sans


# ---------------------------------------------------------------------------------------- marche et budget
def atteindre(sol, poses, arbres, fermes, arrivee):
    s = sol[::2, ::2]
    libre = np.ones(s.shape, bool)

    def fermer(r):
        j, i = cases_rect(r, 0.2)
        d = (j % 2 == 0) & (i % 2 == 0)
        libre[j[d] // 2, i[d] // 2] = False

    for p in poses:
        for c, t, rot, genre in p.boites_monde():
            h = float((np.abs(rot) @ (t / 2))[1])
            if genre == "bloc" and c[1] + h > p.y + 1.6 and c[1] - h < p.y + 4 and min(t[0], t[2]) < 8:
                fermer(cq.rect_boite(0, 0, 0, (c, t, rot, genre)))
    for r in fermes:
        fermer(r)
    for a in arbres:
        t = TRONC.get(a[0], 1.4) * a[4]
        fermer(bm.Rect(a[1], a[2], 1, 0, t / 2, t / 2))
    vu = np.zeros_like(libre)
    d = (int(arrivee[1] - Z0) // 2, int(arrivee[0] - X0) // 2)
    vu[d] = True
    file = C.deque([d])
    while file:
        j, i = file.popleft()
        for b, a in ((j + 1, i), (j - 1, i), (j, i + 1), (j, i - 1)):
            if 0 <= b < s.shape[0] and 0 <= a < s.shape[1] and libre[b, a] and not vu[b, a] and abs(s[b, a] - s[j, i]) <= 2.4:
                vu[b, a] = True
                file.append((b, a))
    return vu


def vus(objets, oeil, cap, rayon=768):
    ux, uz = math.sin(math.radians(cap)), -math.cos(math.radians(cap))
    total = 0
    for x, z, r, tris, dedans in objets:
        dx, dz = x - oeil[0], z - oeil[1]
        d = math.hypot(dx, dz)
        if d > r and (d > rayon or (dx * ux + dz * uz) < d * math.cos(math.radians(54)) - r):
            continue
        total += tris[0 if d < 150 else 1 if d < 350 else 2] + (dedans if d < 80 else 0)
    return total


VUES = {"carrefour": (16676, -4876), "place": (16700, -4825), "gueule de la mine": (16350, -4800),
        "haut nord": (16480, -5100), "haut sud": (16450, -4560), "bas nord": (16900, -5100),
        "bas sud": (16880, -4560), "route de l'Est": (16700, -5300), "route du Fer": (17100, -4910)}


# ---------------------------------------------------------------------------------------- dessin
def dessiner(plan, poses, retirees, arbres, pieces, terrain, meubles, voie, reserves, juges):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(18, 20))
    ax.imshow(terrain, extent=(X0, X1, Z1, Z0), cmap="bone", vmin=340, vmax=470)
    x, z = np.arange(X0, X1 + 1, 4.0), np.arange(Z0, Z1 + 1, 4.0)
    ax.clabel(ax.contour(x, z, terrain[::4, ::4], levels=range(340, 470, 10), colors="#405060", linewidths=0.5),
              fontsize=7)

    def poly(r, couleur, ordre, **k):
        ax.add_patch(plt.Polygon(r.coins(), color=couleur, zorder=ordre, lw=0, **k))

    for q in pieces:
        genre, px, _, pz, sx, _, sz, lacet = q[:8]
        u = (math.cos(math.radians(lacet)), -math.sin(math.radians(lacet)))
        couleur = {"Rue": "#d9cfc0", "Ruelle": "#b8ab98", "Place": "#cbb89a"}.get(genre)
        if couleur:
            poly(bm.Rect(px, pz, *u, sx / 2, sz / 2), couleur, 1)
    for n, xx, _, zz, lacet, _ in voie:
        if n == "rail_droit":
            u = (math.sin(math.radians(lacet)), math.cos(math.radians(lacet)))
            poly(bm.Rect(xx, zz, *u, 12, 2), "#6a3a20", 6)
        else:
            poly(bm.Rect(xx, zz, 1, 0, 3.5, 3.5), "#e08030", 7)
    for p in poses:
        service = p.lot.get("service") or p.lot.get("unique")
        poly(p.emprise, "#B0603A" if service else "#66707A", 4)
        for _, r in p.escaliers:
            poly(r, "#ffffff", 5)
        for r in p.degagements:
            poly(r, "#00c8ff", 5, alpha=0.7)
        if service:
            ax.text(p.x, p.z, p.lot.get("titre", p.nom), color="w", fontsize=9, ha="center", zorder=9,
                    bbox=dict(boxstyle="round,pad=0.15", fc="#000000bb", lw=0))
    for m in meubles:
        couleur = ("#ffe070" if m["nom"] == "lampadaire_pierre_fer" else "#40404c"
                   if m["nom"].startswith(("falaise", "rocher")) else "#7a4fa3" if "ascenseur" in m["nom"] else "#8a6030")
        poly(m["rect"], couleur, 6)
    for r in reserves:
        poly(r, "#ffd400", 7)
    for lot, _ in retirees:
        ax.plot(lot["x"], lot["z"], "x", color="red", ms=12, zorder=8)
    ax.scatter([a[1] for a in arbres], [a[2] for a in arbres], s=30, c="#2e5b3a", zorder=3)
    for nom, (px, _, pz, d, *_r) in juges.items():
        ax.plot(px, pz, "*", color="red" if d else "#00e000", ms=11, mec="black", zorder=10)
    ax.set_xlim(16060, 17320)
    ax.set_ylim(-4080, -5540)
    ax.set_aspect("equal")
    ax.set_title("Cruxmont, vue de dessus calculée (nord en haut, la montagne à gauche). Rouille : services et lieux ; "
                 "gris bleu : maisons ; brun : rails ; jaune clair : lanternes ; jaune vif : meubles de service ; "
                 "étoiles : habitants et récit")
    f.savefig(IMAGE, dpi=80, bbox_inches="tight")


# ---------------------------------------------------------------------------------------- écriture
def gabarit():
    """Le script de pose de Cantelame, avec les noms et les couleurs de Cruxmont, plus les rails et les teintes."""
    t = C.LUAU
    for a, b in (("tools/carte/cantelame_ville.py", "tools/carte/cruxmont_ville.py"), ("ModelesCantelame", "ModelesCruxmont"),
                 ("Cantelame", "Cruxmont"), ('"cnt"', '"crx"'), ("cnt = true", "crx = true"), ("cnt_", "crx_")):
        t = t.replace(a, b)
    debut, fin = t.index("-- Lampes et rempart"), t.index("-- Arbres : feuillage")
    ouvrages = t[debut:fin]
    k = ouvrages.index("-- Pavage")
    lampes = """-- Lanternes : lumière. Bâtiments empruntés à Brasillon : repeints aux couleurs de Cruxmont.
local TEINTES = {
	Stone = Color3.fromRGB(102, 112, 122), Wall = Color3.fromRGB(138, 142, 144), Roof = Color3.fromRGB(92, 88, 92),
	Trim = Color3.fromRGB(176, 96, 58), Wood = Color3.fromRGB(122, 88, 58), Accent = Color3.fromRGB(176, 96, 58),
	Glow = Color3.fromRGB(255, 196, 104),
}
for _, m in ville:GetChildren() do
	if string.match(m.Name, "^crx_lampe_") then
		local p = piece(m, "crx_lueur", Vector3.one, m:GetPivot() * CFrame.new(0, 9, 1.6),
			Color3.fromRGB(255, 196, 104), Enum.Material.Neon)
		p.CanCollide, p.CanQuery, p.CastShadow = false, false, false
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness, l.Parent = p.Color, 22, 1, p
	elseif string.match(tostring(m:GetAttribute("Modele")), "^brasillon_") then
		for _, q in m:GetDescendants() do
			if q:IsA("BasePart") and TEINTES[q.Name] then
				q.Color = TEINTES[q.Name]
			end
		end
	end
end
"""
    suite = ouvrages[k:]
    i, j = suite.index("local STYLES"), suite.index("local ouvrages = dossier")
    suite = suite[:i] + """local STYLES = { -- couleur, matière, on marche dessus (collision)
	Rue = { Color3.fromRGB(122, 124, 128), Enum.Material.Cobblestone, false },
	Ruelle = { Color3.fromRGB(104, 96, 88), Enum.Material.Ground, false },
	Place = { Color3.fromRGB(142, 138, 132), Enum.Material.Cobblestone, false },
	Marche = { Color3.fromRGB(112, 118, 126), Enum.Material.Slate, true },
	Socle = { Color3.fromRGB(92, 100, 110), Enum.Material.Slate, true },
}
""" + suite[j:].replace('p.CanQuery, p.CastShadow = false, string.sub(v[1], 1, 5) == "Voile"',
                        "p.CanQuery, p.CastShadow = false, false").replace("traits de cuivre, voiles d'ombre, ", "")
    voie = """-- Rails couchés sur la pente et wagonnets : « nom x y z lacet pente ».
local voie = dossier("crx_voie")
lire([[
@VOIE@
]], function(v)
	local source = game.ServerStorage.ModelesCruxmont:FindFirstChild(v[1])
	if not source then
		rapport ..= " ; absent de la bibliothèque : " .. v[1]
		return
	end
	local m = source:Clone()
	local solide = string.sub(v[1], 1, 4) ~= "rail"
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			q.Anchored = true
			if not solide then
				q.CanCollide = false
			end
		end
	end
	m.WorldPivot = CFrame.identity
	m:PivotTo(CFrame.new(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]))
		* CFrame.Angles(0, math.rad(tonumber(v[5])), 0) * CFrame.Angles(math.rad(tonumber(v[6])), 0, 0))
	m.Parent = voie
end)
"""
    return t[:debut] + lampes + suite + voie + t[fin:]


def main():
    plan = json.loads((DOSSIER / "plan.json").read_text(encoding="utf-8"))
    print("relief...", flush=True)
    sol, eau = cq.relever()
    t = (R / "src/shared/data/ServicesVilleData.lua").read_text(encoding="utf-8")
    bloc_ = re.search(r"\bcruxmont = \{(.*?)source", t, re.S).group(1)
    services = {n: tuple(map(float, v.split(",")))[::2] for n, v in re.findall(r"(\w+) = \{ ([^}]*) \}", bloc_)}
    emplacements = {}
    for nom, (x, z) in services.items():
        lacet = math.degrees(math.atan2(16700 - x, -4830 - z)) if nom != "poste" else 0.0
        emplacements[nom] = (bm.rect_local(x, z, lacet, *C.EMPLACE[nom]), lacet)
        if nom == "coffre":
            mx, mz = bm.monde(x, z, lacet, -11, 0)
            emplacements["marche"] = (bm.rect_local(mx, mz, lacet, *C.EMPLACE["marche"]), lacet)
    reserves = [r for r, _ in emplacements.values()]
    reserve = np.zeros(sol.shape, bool)
    for r in reserves:
        reserve[cases_rect(r, 2)] = True

    # Ascenseur et falaises : posés d'abord, les maisons s'en écartent.
    objets = []
    for k, o in enumerate(plan["objets"]):
        enfonce = 6.0 if o["nom"].startswith("falaise") else 0.3
        objets.append(poser_objet(o["nom"], o["x"], o["z"], o["lacet"], sol, f"objet_{k}", enfonce))
        reserve[cases_rect(objets[-1]["rect"], 1)] = True
        if o["nom"] == "cruxmont_ascenseur_tour":
            tour = objets[-1]
            for nom, (lx, ly, lz) in (("cruxmont_ascenseur_cabine", (0, 1.2, 0.6)),
                                      ("cruxmont_ascenseur_contrepoids", (0, 2.0, -5.2))):
                x, z = bm.monde(tour["x"], tour["z"], tour["lacet"], lx, lz)
                objets.append(poser_objet(nom, x, z, tour["lacet"], sol, nom.split("_")[-1], y=round(tour["y"] + ly, 2)))
    # La voie de la Coulée reste libre de tout meuble.
    axe = next(o for o in plan["ouvrages"] if o["nom"].startswith("Rails"))["axe"]
    voie, wagons = rails(sol, axe)

    rues = C.grille_rues(plan, sol.shape)
    gens = {q["nom"]: (q["x"], q["z"]) for q in plan["points"] if q["genre"] == "pnj"}
    mine = next(l for l in plan["lots"] if l["nom"] == "cruxmont_bouche_mine")
    completer_fiche("cruxmont_bouche_mine")
    galerie = next(q for q in cq.FICHES["cruxmont_bouche_mine"]["points"] if q["genre"] == "galerie_muree")["pos"]
    devant_galerie = bm.monde(mine["x"], mine["z"], mine["lacet"], galerie[0], -galerie[1] + 2)
    points = {**{f"habitant {k}": v for k, v in gens.items()}, "cruxmont_habitant": P.lire_chapitre(),
              "galerie_muree": tuple(round(v, 1) for v in devant_galerie)}
    print("bâtiments...", flush=True)
    poses, retirees, deplacees, remplaces, occupe = C.placer(plan, sol, eau, rues, reserve, points)
    for p in poses:
        p.cle = f"crx_{p.n}"
    print("mobilier, rails, arbres...", flush=True)
    for o in objets:
        occupe[cases_rect(o["rect"])] = True
    interdit = occupe | rues | reserve
    for x, z in points.values():
        interdit[cases_rect(bm.Rect(x, z, 1, 0, 2.5, 2.5))] = True
    for n, x, _, z, lacet, _p in voie + wagons:
        interdit[cases_rect(bm.Rect(x, z, math.sin(math.radians(lacet)), math.cos(math.radians(lacet)), 12, 3))] = True
    meubles, sans = mobilier(plan, sol, eau, interdit, poses)
    for m in meubles:
        occupe[cases_rect(m["rect"])] = True
    h = C.toitures(poses, objets + meubles, sol.shape)
    arbres, total_arbres, bouges = C.planter(plan, sol, eau, occupe | reserve | (interdit & ~rues), rues, h)

    # Pavage : tout ce qui est en ville, plus l'entrée des routes.
    pieces = []
    x, z = np.meshgrid(np.arange(X0, X1 + 1.0), np.arange(Z0, Z1 + 1.0))
    dehors = ((x - P.RUE_CENTRE[0]) / (P.RAYON_X * 1.15)) ** 2 + ((z - P.RUE_CENTRE[1]) / (P.RAYON_Z * 1.15)) ** 2 > 1
    sous = np.zeros(sol.shape, bool)
    for p in poses:
        sous[cases_rect(p.plancher)] = True
    for k, r in enumerate(plan["rues"].values()):
        genre = "Rue" if r["genre"] == "secondaire" else "Ruelle"
        C.ruban(pieces, genre, r["axe"], r["largeur"], sol, dehors | sous, 0.5,
                0.16 + (0.08 if genre == "Rue" else 0) + 0.004 * (k % 12))
    xs, zs = np.array(plan["place"]).T
    for cx in np.arange(xs.min() + 4, xs.max(), 8.0):
        for cz in np.arange(zs.min() + 4, zs.max(), 8.0):
            if C.dans(plan["place"], [(cx, cz)])[0] and not sous[cases_rect(bm.Rect(cx, cz, 1, 0, 4, 4))].any():
                gx = (float(sol[ij(cx + 4, cz)]) - float(sol[ij(cx - 4, cz)])) / 8
                gz = (float(sol[ij(cx, cz + 4)]) - float(sol[ij(cx, cz - 4)])) / 8
                pieces.append(("Place", cx, float(sol[ij(cx, cz)]) + 0.1, cz, 8.1, 0.5, 8.1, 0.0,
                               -math.degrees(math.atan(gz)), math.degrees(math.atan(gx))))
    for p in poses:
        for genre, b in [("Marche", b) for b, _ in p.escaliers] + [(g, b) for b, g in p.appuis]:
            pieces.append((genre, *b[0], *b[1], math.degrees(math.atan2(b[2][0, 2], b[2][0, 0])), 0.0))

    print("contrôles...", flush=True)
    decor = objets + meubles
    fermes = reserves + [m["rect"] for m in decor if m["nom"] != "lampadaire_pierre_fer"
                         and not m["nom"].startswith("cruxmont_ascenseur_c")]
    fermes += [bm.Rect(x, z, 1, 0, 3, 3) for _, x, _, z, _, _ in wagons]
    arrivee = plan["arrivee"]
    vu = atteindre(sol, poses, arbres, fermes, (arrivee["x"], arrivee["z"]))
    fautes = []
    for lot, motifs in retirees:
        if lot.get("unique"):
            fautes.append(f"service ou lieu sans place : {lot['nom']} {motifs}")
    for k, p in enumerate(poses):
        for o in poses[k + 1:]:
            if math.dist((p.x, p.z), (o.x, o.z)) < 150 and p.emprise.touche(o.emprise):
                fautes.append(f"chevauchement : {p.n} {p.nom} / {o.n} {o.nom}")
        j, i = cases_rect(p.plancher)
        if (sol[j, i] > p.y + 0.05).any():
            fautes.append(f"enfoncé : {p.n} {p.nom}")
        if eau[j, i].any():
            fautes.append(f"dans l'eau : {p.n} {p.nom}")
        if not p.appuis and p.y + max(p.f["bas"], -3.0) > float(sol[j, i].min()) + 0.1:
            fautes.append(f"flotte : {p.n} {p.nom}")
        if rues[j, i].any() and p.nom != "cruxmont_bouche_mine":
            fautes.append(f"rue mordue par {p.n} {p.nom}")
        voisines = [o for o in poses if o is not p and math.dist((o.x, o.z), (p.x, p.z)) < 110]
        if cq.verifier_marche(p, sol, voisines):
            fautes.append(f"porte pas atteinte à pied : {p.n} {p.nom}")
        if cq.porte_bouchee(p):
            fautes.append(f"porte bouchée : {p.n} {p.nom}")
        if not any(C.proche(vu, *a["pied"]) for a in p.acces):
            fautes.append(f"coupé de la ville : {p.n} {p.nom}")
        if not p.lot.get("unique") and any(p.emprise.touche(r) for r in reserves):
            fautes.append(f"meuble de service dans {p.n} {p.nom}")
    for k, m in enumerate(decor):
        cabine = m["nom"].startswith("cruxmont_ascenseur")
        for p in poses:
            if math.dist((p.x, p.z), (m["x"], m["z"])) < 120 and p.emprise.touche(m["rect"], -0.05):
                fautes.append(f"{m['cle']} ({m['nom']}) traverse {p.n} {p.nom}")
        for o in decor[k + 1:]:
            if not (cabine and o["nom"].startswith("cruxmont_ascenseur")) and \
                    math.dist((o["x"], o["z"]), (m["x"], m["z"])) < 70 and m["rect"].touche(o["rect"], -0.05):
                fautes.append(f"meubles qui se traversent : {m['cle']} / {o['cle']}")
    for _, x, _, z, _, _ in voie:
        r = bm.Rect(x, z, 1, 0, 2, 2)
        fautes += [f"rail sous {p.n} {p.nom}" for p in poses if p.nom != "cruxmont_bouche_mine" and p.emprise.touche(r)]
    for a in arbres:
        if C.traverse_toit(a[0], a[1], a[5], a[2], a[3], a[4], h):
            fautes.append(f"arbre dans un toit : {a[0]} ({a[1]:.0f}, {a[2]:.0f})")
    pente, f_pentes = C.pentes(plan, sol, eau)
    fautes += f_pentes
    solides = [b for p in poses for b in p.boites_monde() + [q for q, _ in p.escaliers]]
    solides += [b for m in decor for b in C._boites_meuble(m)]
    ville = [(P.RUE_CENTRE[0] + P.RAYON_X * 1.15 * math.cos(a), P.RUE_CENTRE[1] + P.RAYON_Z * 1.15 * math.sin(a))
             for a in np.linspace(0, 2 * math.pi, 64)]
    juges = C.juger_points(points, sol, eau, vu, solides, poses, ville)
    for nom, (x, _, z, d, prop, _d) in juges.items():
        if d and prop is None:
            fautes.append(f"point sans place : {nom} ({x:.0f}, {z:.0f}) {d}")
    for nom, (r, lacet) in emplacements.items():
        if not C.proche(vu, *r.c, 8):
            fautes.append(f"service pas atteint à pied : {nom}")

    objets_vus = [(p.x, p.z, math.hypot(p.emprise.a, p.emprise.b), p.f["tris"], p.f["dedans"]) for p in poses]
    objets_vus += [(a[1], a[2], 8 * a[4], cq.fiche(a[0])["tris"], 0) for a in arbres]
    objets_vus += [(m["x"], m["z"], 13, cq.FICHES[m["nom"]]["tris"], 0) for m in decor]
    for n, x_, _, z_, _, _p in voie + wagons:
        objets_vus.append((x_, z_, 13, completer_fiche(n)["tris"], 0))
    pires = {n: max(vus(objets_vus, o, c) for c in range(0, 360, 45)) for n, o in VUES.items()}
    for n, q in pires.items():
        if q > PLAFOND:
            fautes.append(f"budget : {q} triangles vus ({n}), plafond {PLAFOND}")

    reperes = []
    for nom, (r, lacet) in emplacements.items():
        x, z = (float(v) for v in r.c)
        reperes.append((f"service_{nom}", x, float(sol[ij(x, z)]), z, lacet))
    for p in poses:
        if p.lot.get("service"):
            a = p.acces[0]
            ox, y, oz = a["porte"]
            ux, uz = a["normale"]
            reperes.append((f"porte_{p.lot['service']}", ox + 3 * ux, y, oz + 3 * uz, math.degrees(math.atan2(ux, uz))))
    for nom, (x, y, z, d, prop, _d) in juges.items():
        if d and prop:
            x, z = prop
            y = float(sol[ij(x, z)])
        reperes.append((re.sub(r"[ '’]+", "_", nom), x, y, z, 0.0))
    reperes.append(("arrivee", arrivee["x"], float(sol[ij(arrivee["x"], arrivee["z"])]), arrivee["z"], 0.0))

    n3 = lambda v: f"{float(v):.2f}".rstrip("0").rstrip(".")
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.1f} sol=garder cle={p.cle}" for p in poses]
    l_meubles = [f"{m['nom']} {m['x']:.1f} {m['z']:.1f} {m['lacet']:.0f} y={m['y']:.1f} sol=garder cle={m['cle']}"
                 for m in decor]
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in pieces]
    l_arbres = [f"{n} {x:.1f} {y:.1f} {z:.1f} {lac:g} {e:g} {TRONC.get(n, 1.4) * e:.2f}" for n, x, z, lac, e, y in arbres]
    l_reperes = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    l_voie = [" ".join([q[0], *map(n3, q[1:])]) for q in voie + wagons]
    texte = gabarit()
    for cle, v in (("@POSES@", l_poses), ("@MEUBLES@", l_meubles), ("@PIECES@", l_pieces), ("@ARBRES@", l_arbres),
                   ("@REPERES@", l_reperes), ("@VOIE@", l_voie)):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "poser.luau", texte)
    imp.ecrire(DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "meubles": l_meubles, "pieces": l_pieces, "arbres": l_arbres, "voie": l_voie,
         "reperes": l_reperes, "retires": [{"n": q["n"], "nom": q["nom"]} for q, _ in retirees],
         "remplaces": [{"n": n, "plan": a, "pose": b} for n, a, b in remplaces]}, ensure_ascii=False, indent=0))
    dessiner(plan, poses, retirees, arbres, pieces, sol, decor, voie + wagons, reserves, juges)

    boites = sum(len(p.f["boites"]) for p in poses)
    maillages = sum(p.f["pieces"] for p in poses) + sum(cq.FICHES[m["nom"]]["pieces"] for m in decor)
    print(f"{len(poses)} bâtiments posés sur {len(plan['lots'])} ; {len(deplacees)} déplacés "
          f"(au plus {max((d for _, d in deplacees), default=0):.0f} studs) ; {len(remplaces)} remplacés")
    for lot, motifs in retirees:
        print(f"  retiré : {lot['n']} {lot['nom']} {motifs}")
    print(f"{len(decor)} objets et meubles ; sans place : {len(sans)} {[s[0] for s in sans]}")
    print(f"{len(arbres)} arbres sur {total_arbres} ({bouges} décalés) ; {len(voie)} rails, {len(wagons)} wagonnets")
    print(f"pièces : environ {maillages} maillages et {boites} boîtes (bâtiments), {len(pieces)} pièces ajoutées ; "
          f"pente max d'une rue {pente:.2f} par stud")
    print(f"escaliers : {sum(len(p.escaliers) for p in poses)} marches ; socles : {sum(len(p.appuis) for p in poses)}")
    print("triangles vus (pire cap, rayon 768) : " + " ; ".join(f"{n} {q}" for n, q in pires.items()))
    for nom, (x, y, z, d, prop, dedans_) in juges.items():
        print(f"point {nom} : ({x:.0f}, {y:.1f}, {z:.0f}) {d or 'bon'}"
              + (f" -> ({prop[0]:.0f}, {prop[1]:.0f})" if prop else ""))
    for nom, x, y, z, _ in reperes:
        if nom.startswith(("service_", "porte_", "galerie")):
            print(f"repère {nom} : {{ {x:.1f}, {y:.1f}, {z:.1f} }}")
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
    return 1 if fautes else 0


if __name__ == "__main__":
    raise SystemExit(main())
