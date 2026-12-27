"""Refait la carte du continent d'un seul tenant et la contrôle : relief, routes, biomes, export vers le jeu.

Usage : python tools/carte/chaine.py            (tout refaire, environ 6 minutes, puis contrôler)
        python tools/carte/chaine.py --controle (contrôler seulement)

docs/carte/etat_chaine.json n'existe que si la dernière exécution est allée au bout ET a réussi ses contrôles ; il porte
l'empreinte de chaque fichier produit. Absent ou en désaccord : ne se fier à aucun fichier, relancer.
"""
import hashlib
import json
import os
import re
import subprocess
import sys
import time

import numpy as np

RACINE = os.path.abspath(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", ".."))
SORTIE, DOCS = os.path.join(RACINE, "simulations", "carte", "sortie"), os.path.join(RACINE, "docs", "carte")
LUA = os.path.join(RACINE, "src", "shared", "data", "carte")
ETAT = os.path.join(DOCS, "etat_chaine.json")
ETAPES = ["simulations/carte/relief.py", "tools/carte/tracer_routes.py", "simulations/carte/biomes.py", "tools/carte/exporter_grille.py"]
JEU, E = 0.5, 33000.0


def produits():
    noms = [os.path.join(SORTIE, f"{n}.npy") for n in ("hauteur", "eau", "biomes")]
    noms += [os.path.join(DOCS, f"{n}.json") for n in ("rivieres", "lacs", "routes")]
    return noms + [os.path.join(LUA, f) for f in sorted(os.listdir(LUA)) if re.fullmatch(r"(Hauteur\d+|Biomes|Eaux|Horizon|Routes|init)\.lua", f)]


def empreintes():
    return {os.path.relpath(p, RACINE).replace(os.sep, "/"): hashlib.sha256(open(p, "rb").read()).hexdigest()[:16] for p in produits()}


def controler():
    """Liste (réussi, message) : tout ce que le relief promet, relu sur les fichiers produits."""
    h, eau = np.load(os.path.join(SORTIE, "hauteur.npy")).astype(float) * JEU, np.load(os.path.join(SORTIE, "eau.npy"))
    b = np.load(os.path.join(SORTIE, "biomes.npy"))
    officiel = json.load(open(os.path.join(RACINE, "docs", "refonte", "donnees", "carte_orrevane.json"), encoding="utf-8"))
    routes = json.load(open(os.path.join(DOCS, "routes.json"), encoding="utf-8"))
    champs = np.load(os.path.join(SORTIE, "plan_champs.npz"))
    regions = [r["id"] for r in json.load(open(os.path.join(DOCS, "plan_regions.json"), encoding="utf-8"))["regions"]]
    slugs = re.findall(r'^    \("([a-z_]+)", "', open(os.path.join(RACINE, "simulations", "carte", "biomes.py"), encoding="utf-8").read(), re.M)
    n = h.shape[0]
    case = 2 * E / (n - 1)
    x = np.linspace(-E, E, n)
    X, Z = np.meshgrid(x, x)
    r = []

    def dire(ok, message):
        r.append((bool(ok), message))

    f = np.load(os.path.join(RACINE, "simulations", "carte", "val_daube_fige.npz"))
    s = np.s_[int(f["i0"]):int(f["i0"]) + f["hauteur"].shape[0], int(f["j0"]):int(f["j0"]) + f["hauteur"].shape[1]]
    # Le jeu lit deux cases au-delà du rectangle sculpté (cubique, frontières de biome dentelées) : 135 studs.
    x0, x1, z0, z1 = f["zone"]
    dans = ((X > x0 - 135) & (X < x1 + 135) & (Z > z0 - 135) & (Z < z1 + 135))[s]
    dire(np.array_equal(np.load(os.path.join(SORTIE, "hauteur.npy"))[s][dans], f["hauteur"].astype(np.float32)[dans]) and np.array_equal(b[s], f["biomes"]),
         f"Val d'Aube : {int(dans.sum())} cases de relief et de biome identiques au bit près")
    terre = champs["land"]
    km2 = case * case / 1e6
    glace = (b == slugs.index("glacier")) & terre
    dire(glace.sum() >= 40, f"glacier : {glace.sum() * km2:.2f} km2, plus haut point {h[glace].max() if glace.any() else 0:.0f}")
    sable = terre & (champs["region_idx"] == regions.index("mer_de_sable"))
    part = (b[sable] == slugs.index("desert_dunes")).mean() * 100
    dire(part >= 25, f"dunes : {part:.1f} % de la Mer de Sable (25 au moins)")
    dire(2600 <= h.max() <= 2801, f"plus haut sommet : {h.max():.0f}")
    pic = np.hypot(X - 11000, Z - 5250)
    dire(h[pic < 700].max() > 1850 and h[pic < 130].max() < h[pic < 700].max() - 250, f"Mont Ardent : lèvre {h[pic < 700].max():.0f}, cratère {h[pic < 130].min():.0f}")
    pente = np.hypot(*np.gradient(h, case))
    for v in officiel["villes"]:
        dans = (np.hypot(X - v["x"], Z - v["z"]) < v["rayon"] * 0.8) & terre & (eau == 0)
        m, q = np.median(pente[dans]), np.percentile(pente[dans], 95)
        dire(m <= 0.22 and q <= 0.75, f"terrasses de {v['id']} : pente médiane {m:.2f}, 95 % {q:.2f}")
    attendues = {v["id"] for v in officiel["routes"]}
    dire(attendues <= set(routes), f"routes tracées : {len(attendues & set(routes))} sur {len(attendues)}")
    from scipy import ndimage as ndi
    for nom, v in routes.items():
        p = np.array(v["points"])
        d = np.hypot(*np.diff(p[:, :2], axis=0).T)
        raide = float((np.abs(np.diff(p[:, 2])) / np.maximum(d, 1)).max())
        sol = ndi.map_coordinates(h, [(p[:, 1] + E) / case, (p[:, 0] + E) / case], order=3, mode="nearest")
        ecart, plafond = np.abs(sol - p[:, 2]), 0.255 if nom in ("montee_des_pelerins", "porte_sud") else 0.175
        dire(raide <= plafond and np.percentile(ecart, 99) < 45 and d.max() < 40,
             f"{nom} : {v['longueur']} studs, pente max {raide:.3f} (limite {plafond}), talus 99 % {np.percentile(ecart, 99):.0f}, max {ecart.max():.0f}, {len(v['ponts'])} ponts")
    sources = {f: os.path.getsize(os.path.join(LUA, f)) for f in os.listdir(LUA)}
    dire(max(sources.values()) < 195_000, f"modules : {len(sources)}, le plus gros {max(sources.values())} octets (limite Roblox 200 000)")
    return r


def main():
    if "--controle" not in sys.argv:
        if os.path.exists(ETAT):
            os.remove(ETAT)
        for etape in ETAPES:
            t = time.time()
            print(f"=== {etape}", flush=True)
            fait = subprocess.run([sys.executable, os.path.join(RACINE, etape)], env={**os.environ, "PYTHONIOENCODING": "utf-8"})
            if fait.returncode:
                raise SystemExit(f"chaîne arrêtée à {etape}")
            print(f"    {time.time() - t:.0f} s", flush=True)
    resultats = controler()
    for ok, message in resultats:
        print(("OK     " if ok else "ÉCHEC  ") + message)
    if not all(ok for ok, _ in resultats):
        if os.path.exists(ETAT):
            os.remove(ETAT)
        raise SystemExit("contrôle en échec : etat_chaine.json n'est pas écrit")
    json.dump({"date": time.strftime("%Y-%m-%d %H:%M"), "empreintes": empreintes()}, open(ETAT, "w", encoding="utf-8"), indent=1)
    print("chaîne complète et contrôlée")


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    main()
