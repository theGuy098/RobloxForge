#!/usr/bin/env python3
"""Vérifie sans Studio qu'un bâtiment assemblé par assembler_batiment.luau correspond aux secteurs exportés par Blender.

Usage : python3 tools/batiments/verifier_assemblage.py <nom> [chemin de lune]
Simule un import des kits tourné de 180° et à la mauvaise échelle, lance l'assembleur dans Lune, puis compare la boîte
englobante de chaque MeshPart posé avec celle du même objet dans secteur_*.glb. Ne remplace pas un essai dans Studio.
"""
import json, pathlib, struct, subprocess, sys, tempfile

RACINE = pathlib.Path(__file__).resolve().parents[2]


def noeuds(chemin):
    """(nom, 8 coins) de chaque mesh d'un GLB, en repère glTF (= repère Roblox)."""
    d = chemin.read_bytes()
    g = json.loads(d[20:20 + struct.unpack("<I", d[12:16])[0]])
    for n in g["nodes"]:
        if "mesh" not in n:
            continue
        pr = g["meshes"][n["mesh"]]["primitives"]
        assert len(pr) == 1, f"{n['name']} : plusieurs matériaux"
        a = g["accessors"][pr[0]["attributes"]["POSITION"]]
        t, s = n.get("translation", (0, 0, 0)), n.get("scale", (1, 1, 1))
        x, y, z, w = n.get("rotation", (0, 0, 0, 1))
        R = ((1 - 2 * (y * y + z * z), 2 * (x * y - z * w), 2 * (x * z + y * w)),
             (2 * (x * y + z * w), 1 - 2 * (x * x + z * z), 2 * (y * z - x * w)),
             (2 * (x * z - y * w), 2 * (y * z + x * w), 1 - 2 * (x * x + y * y)))
        coins = [[t[i] + sum(R[i][k] * s[k] * (a["max"] if m >> k & 1 else a["min"])[k] for k in range(3))
                  for i in range(3)] for m in range(8)]
        yield n["name"], [min(c[i] for c in coins) for i in range(3)], [max(c[i] for c in coins) for i in range(3)]


def main():
    nom = sys.argv[1]
    lune = sys.argv[2] if len(sys.argv) > 2 else "lune"
    dossier = RACINE / "art/export/batiments" / nom
    kits = [n for f in sorted(dossier.glob("kit_*.glb")) for n in noeuds(f)]
    with tempfile.TemporaryDirectory() as tmp:
        tmp = pathlib.Path(tmp)
        (tmp / "kits.json").write_text(json.dumps([[a, b, c] for a, b, c in kits]))
        subprocess.run([lune, "run", str(RACINE / "tools/batiments/simuler_studio.luau"),
                        str(dossier / f"plan_{nom}.rbxmx"), str(tmp / "kits.json"), str(tmp / "sortie.txt")], check=True)
        obtenu = {}
        for l in (tmp / "sortie.txt").read_text().splitlines():
            n, *v = l.split(" ")
            obtenu.setdefault(n, []).append(tuple(map(float, v)))
    attendu = {}
    for f in sorted(dossier.glob("secteur_*.glb")):
        for n, a, b in noeuds(f):
            attendu.setdefault(n.split("__")[0], []).append((*a, *b))
    erreurs, pire = [], 0.0
    for n in sorted(set(attendu) | set(obtenu)):
        a, o = attendu.get(n, []), obtenu.get(n, [])
        if len(a) != len(o):
            erreurs.append(f"{n} : {len(o)} pièces posées, {len(a)} attendues")
            continue
        grille = {}
        for p in o:
            grille.setdefault(tuple(round(v) for v in p[:3]), []).append(p)
        for p in a:
            c = [round(v) for v in p[:3]]
            cand = [q for i in (-1, 0, 1) for j in (-1, 0, 1) for k in (-1, 0, 1)
                    for q in grille.get((c[0] + i, c[1] + j, c[2] + k), ())]
            e = min((max(abs(u - v) for u, v in zip(p, q)) for q in cand), default=9e9)
            pire = max(pire, e if e < 9e9 else 0)
            if e > 0.3:
                erreurs.append(f"{n} : pièce mal placée ou absente vers {c}")
    total = sum(map(len, attendu.values()))
    print(f"{nom} : {total} MeshParts comparés, écart maximal {pire:.3f} stud, {len(erreurs)} erreur(s)")
    print("\n".join(erreurs[:15]))
    sys.exit(bool(erreurs))


main()
