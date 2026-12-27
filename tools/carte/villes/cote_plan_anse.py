"""Plan de l'Anse-aux-Mouettes : village de pêcheurs éparpillé derrière la dune, autour d'une anse de sable.

    lune run tools/carte/villes/cote_relief.luau -- -25900 -25060 11580 12380 art/export/envoi/cote/anse_nat.json
    python tools/carte/villes/cote_plan_anse.py      -> art/export/envoi/cote/anse.npz, anse_plan.json, planche .jpg

Le vent vient de la mer, à l'ouest : les maisons penchent et leur côté -X doit lui faire face. Leurs façades regardent donc
le sud, à 30 degrés près. Aucune rue droite : des sentiers de sable de porte en porte.
"""
import json
import math
import sys

import cote_plan as cp
import numpy as np
from scipy import ndimage as ndi
from shapely import contains_xy, distance, points
from shapely.geometry import LineString

CP, DER, PAS = cp.CP, cp.DER, cp.PAS
PLACE = (-25312.0, 11968.0)
CRIQUE = (-25652.0, 11965.0, 128.0, 165.0)   # centre, demi-axes : la mer entre dans les terres
TERTRE = (-25452.0, 12178.0, 13.0, 62.0)     # la chapelle domine l'anse : x, z, y, rayon
JETEE = 11962.0

BOIS = [[172, 158, 138], [150, 134, 112], [186, 172, 150], [138, 126, 110]]
VOLETS = [[138, 158, 146], [92, 124, 148], [150, 92, 78], [176, 150, 104], [110, 134, 104]]
TOITS = [[74, 92, 104], [62, 78, 89], [92, 88, 92]]
# modèle, x, z, lacet
MAISONS = [
    (1, -25492, 11868, 12), (3, -25510, 11918, -14), (4, -25444, 11902, 8), (2, -25428, 11838, -18), (5, -25392, 11884, 16),
    (3, -25500, 12036, 10), (2, -25446, 12028, 22), (1, -25408, 11978, -24), (4, -25392, 12058, -8), (5, -25462, 12090, 6),
    (2, -25340, 11906, 26), (4, -25306, 12030, 14), (1, -25344, 12092, -12), (3, -25268, 11918, 20), (4, -25478, 11800, -10)]


def poses():
    alea = np.random.default_rng(11)
    for k, x, z, lac in MAISONS:
        coul = {"Wood": BOIS[alea.integers(4)], "Accent": VOLETS[alea.integers(5)], "Roof": TOITS[alea.integers(3)]}
        cp.poser(f"{CP}anse_maison_{k}", x, z, 4.0 if x < -25480 else 5.0, lac, couleurs={a: [int(v) for v in b] for a, b in coul.items()})
    cp.poser(CP + "anse_chapelle", TERTRE[0], TERTRE[1], TERTRE[2], -20)
    cp.poser(CP + "anse_fumoir", -25538, 11874, 3.6, 24)
    cp.poser(CP + "anse_dune_a", -25404, 12058 - 34, 4.6, 30, solide=False)
    for x, z, lac, nom in ((-25540, 12004, 20, "anse_sechoir_filets"), (-25530, 12074, -30, "anse_sechoir_filets"),
                           (-25528, 11836, 70, "anse_sechoir_poisson"), (-25516, 11896 - 58, 80, "anse_sechoir_poisson"),
                           (-25452, 11962, 14, "anse_sechoir_poisson"), (-25366, 11946, -20, "anse_sechoir_filets")):
        cp.poser(CP + nom, x, z, 3.6 if x < -25480 else 5.0, lac)
    for x, z, lac in ((-25582, 12118, 15), (-25560, 11802, -10), (-25574, 12160, -40), (-25550, 11770, 30)):
        cp.poser(CP + "anse_dune_b", x, z, 3.0, lac, solide=False)
    # La jetée : pontons au ras de l'eau, deux branches au bout
    for k in range(6):
        cp.poser(DER + "ponton", -25534 - 16 * k, JETEE, -1.2, 0 if k % 2 else 180, solide=False)
    for signe in (-1, 1):
        cp.poser(DER + "ponton", -25622, JETEE + signe * 11.0, -1.2, 90, solide=False)
    teintes = [[150, 92, 78], [92, 124, 148], [138, 158, 146], [214, 196, 150]]
    for i, (x, z, y, lac) in enumerate((
            (-25566, 11952, -1.5, 4), (-25592, 11973, -1.5, 176), (-25612, 11944, -1.5, 80), (-25640, 11978, -1.5, 100), (-25700, 11900, -1.5, 40),
            (-25690, 12050, -1.5, 130), (-25534, 11930, 2.2, 20), (-25530, 12026, 2.2, -24), (-25536, 12050, 2.0, -10), (-25540, 11908, 1.8, 38))):
        cp.poser(DER + "barque", x, z, y, lac, solide=y > 0, couleurs={"Accent": teintes[i % 4]})
    for x, z, lac, nom in ((-25520, 11946, 30, "caisses"), (-25518, 11980, -20, "tonneaux"), (-25430, 11868, 60, "caisses"),
                           (-25330, 11990, 15, "tonneaux")):
        cp.poser(DER + nom, x, z, 3.4 if x < -25480 else 4.6, lac)
    cp.poser("val_daube_champs/tas_de_bois", -25556 + 44, 11858 - 6, 3.8, 110)


def relief(nat):
    w, dz = nat["w"], nat["d"]
    X, Z = np.meshgrid(nat["x0"] + (np.arange(w) + 0.5) * PAS, nat["z0"] + (np.arange(dz) + 0.5) * PAS)
    N = np.array(nat["hauteurs"], float).reshape(dz, w) / 10
    naturel = np.array(nat["noms"], dtype=object)[np.array(nat["sols"]).reshape(dz, w)]
    sol = naturel.copy()
    alea = np.random.default_rng(8)

    def bruit(s):
        b = ndi.gaussian_filter(alea.normal(size=X.shape), s)
        return b / b.std()

    fin, large = bruit(4), bruit(11)
    H = N + 0.35 * fin * cp.lisse(1, 4, N) + 0.8 * np.clip(large, -1, 2) * cp.lisse(3, 5, N + 1)
    cx, cz, ax, az = CRIQUE
    # Crique : plage en pente douce jusqu'à l'eau, puis des fonds de 9 studs.
    r = (np.hypot((X - cx) / ax, (Z - cz) / az) - 1) * ax + 7 * large
    H = np.where(X < cx, H, np.minimum(H, np.where(r < 0, np.maximum(-9.0, 0.11 * r - 0.6), -0.6 + 0.085 * r + 0.2 * fin)))
    H = np.where((X >= cx) & (r < 14), np.where(r < 0, np.maximum(-9.0, 0.11 * r - 0.6), -0.6 + 0.085 * r), H)
    # Cordon de dunes de part et d'autre du village
    dune = np.exp(-((r - 66) / 20) ** 2) * cp.lisse(70, 130, np.abs(Z - cz)) * (3.4 + 1.8 * large) * (X > cx)
    H += np.clip(dune, 0, 8)
    # Tertre de la chapelle, avec ses rochers côté mer
    d = np.hypot(X - TERTRE[0], (Z - TERTRE[1]) * 0.85) + 5 * large
    H = np.maximum(H, TERTRE[2] - np.clip(d - 26, 0, None) * np.where(X < TERTRE[0] - 10, 0.42, 0.2))
    # Récif au nord de l'anse
    for x, z, y, s in ((-25640, 11762, 5, 16), (-25672, 11780, 3, 12), (-25700, 11750, 7, 20), (-25628, 12196, 6, 18), (-25664, 12214, 9, 20)):
        d = np.hypot(X - x, Z - z) + 4 * fin
        t = y - np.clip(d - s, 0, None) * 1.1
        sol[(t > H) & (t > -9)] = "Rock"
        H = np.maximum(H, np.where(d < s + 22, t, -99))

    herbe = (H > 3.6) & (r > 58)
    sol[(H <= 3.6) | (r < 58)] = "Sand"
    sol[herbe & (0.8 * large + 0.6 * fin > -0.35)] = "Grass"
    sol[herbe & (0.8 * large + 0.6 * fin <= -0.35)] = "Sand"
    pente = np.hypot(*np.gradient(H, PAS))
    for x, z, y, s in ((-25640, 11762, 5, 16), (-25672, 11780, 3, 12), (-25700, 11750, 7, 20), (-25628, 12196, 6, 18), (-25664, 12214, 9, 20)):
        sol[(np.hypot(X - x, Z - z) + 4 * fin < s + 8) & (H > -4)] = "Rock"
    sol[(pente > 0.75) & (H > 1)] = "Limestone"
    cp.aplanir(H, X, Z, 1.5, 12.0)

    # Sentiers : de la place à la jetée, aux portes, à la chapelle ; les deux routes finissent sur la place.
    def lire(x, z):
        return float(H[int((z - nat["z0"]) / PAS), int((x - nat["x0"]) / PAS)])

    def sentier(pts, demi, nom, souple=True):
        ligne = LineString(pts)
        ech = np.arange(0, ligne.length, 6.0)
        axe = ndi.gaussian_filter1d(np.array([ligne.interpolate(e).coords[0] for e in ech]), 3, axis=0, mode="nearest")
        haut = ndi.gaussian_filter1d([lire(*a) for a in axe], 4, mode="nearest")
        cp.chemin(H, X, Z, sol, [(*a, h) for a, h in zip(axe, haut)], demi, nom, 7.0)

    for route in nat["routes"]:
        trace = [q for q in route["points"] if nat["x0"] - 200 < q[0] < nat["x0"] + w * PAS + 200 and nat["z0"] - 200 < q[1] < nat["z0"] + dz * PAS + 200]
        if math.dist(trace[0][:2], PLACE) < math.dist(trace[-1][:2], PLACE):
            trace.reverse()
        trace = [q for q in trace if math.dist(q[:2], PLACE) > 70]
        cp.chemin(H, X, Z, sol, [tuple(q[:3]) for q in trace] + [(*PLACE, lire(*PLACE))], 6.0, "Ground", 14.0)
    sentier([PLACE, (-25370, 11962), (-25424, 11944), (-25480, 11958), (-25524, 11962)], 5.0, "Ground")
    sentier([(-25424, 11944), (-25440, 11874), (-25462, 11842), (-25500, 11832), (-25528, 11850)], 3.6, "Ground")
    sentier([(-25424, 11946), (-25424, 12000), (-25420, 12080), (-25424, 12130), (-25444, 12154)], 3.6, "Ground")
    sentier([PLACE, (-25318, 11942), (-25306, 11936), (-25268, 11944)], 3.6, "Ground")
    sentier([PLACE, (-25330, 12050), (-25348, 12116)], 3.6, "Ground")
    r2 = np.hypot(X - PLACE[0], Z - PLACE[1]) + 4 * fin
    H = H + (lire(*PLACE) - H) * (1 - cp.lisse(16, 40, r2))
    sol[r2 < 19] = "Cobblestone"

    est, bas = nat["x0"] + w * PAS, nat["z0"] + dz * PAS
    f = cp.lisse(10, 80, np.minimum.reduce([X - nat["x0"], est - X, Z - nat["z0"], bas - Z]))
    H = N + (H - N) * f
    sol = np.where(f < 0.4, naturel, sol)
    for _, poly, y in cp.EMPRISES:
        if y > 2.5:
            m = contains_xy(poly.buffer(0.5), X, Z)
            sol[m & (sol == "Grass")] = "Sand"
    _ = distance, points
    niveau = np.where(H < 0, 0.0, np.nan)
    return X, Z, H, sol, niveau


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    nat = json.loads((cp.ENVOI / "anse_nat.json").read_text())
    poses()
    X, Z, H, sol, niveau = relief(nat)
    cp.ESCALIERS, cp.RAMPES = [], []
    print("\n".join(cp.controler(H, X, Z)) or "aucune faute")
    print(f"{len(cp.POSES)} poses, {sum(cp.fiche(p['cle'])['tri'] for p in cp.POSES)} triangles, "
          f"{sum(cp.fiche(p['cle'])['pieces'] for p in cp.POSES)} pièces")
    np.savez_compressed(cp.ENVOI / "anse.npz", H=H.astype(np.float32), sol=sol.astype(str), niveau=niveau.astype(np.float32),
                        x0=nat["x0"], z0=nat["z0"])
    cp.imp.ecrire(cp.ENVOI / "anse_plan.json", json.dumps({"poses": cp.POSES}, ensure_ascii=False))
    if "--sans-planche" not in sys.argv:
        cp.planche(X, Z, H, sol, niveau, cp.RACINE / "docs/captures/ville_cote/plan_anse.jpg", (-25780, -25180, 11680, 12290), 2.2, "Anse-aux-Mouettes")


if __name__ == "__main__":
    main()
