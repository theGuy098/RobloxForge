"""Lecture de src/shared/data/Bestiary.lua (Python pur, sans Blender). Source unique : noms, tailles, couleurs, détails."""
import os
import re

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__)))))
BESTIARY = os.path.join(RACINE, "src", "shared", "data", "Bestiary.lua")


def _valeur(tokens, pos):
    tok = tokens[pos[0]]
    pos[0] += 1
    if tok == "{":
        items, champs = [], {}
        while tokens[pos[0]] != "}":
            if tokens[pos[0] + 1] == "=":
                cle = tokens[pos[0]]
                pos[0] += 2
                champs[cle] = _valeur(tokens, pos)
            else:
                items.append(_valeur(tokens, pos))
            if tokens[pos[0]] == ",":
                pos[0] += 1
        pos[0] += 1
        return champs if champs else items
    if tok.startswith('"'):
        return tok[1:-1]
    if tok in ("true", "false"):
        return tok == "true"
    return float(tok)


def lire_zones(chemin=BESTIARY):
    with open(chemin, encoding="utf-8") as f:
        texte = "\n".join(l for l in f.read().split("\n") if not l.lstrip().startswith("--"))
    cle = "zones = "
    tokens = re.findall(r'"[^"]*"|-?\d+(?:\.\d+)?|\w+|[{}=,]', texte[texte.index(cle) + len(cle):])
    return _valeur(tokens, [0])


def especes_region(region):
    """Liste ordonnée : espèces normales puis boss, chacune avec `boss` (bool) et `region`."""
    for z in lire_zones():
        if z.get("region") == region:
            res = []
            for s in z["species"]:
                s = dict(s, boss=False, region=region)
                res.append(s)
            for s in z.get("bosses", []):
                s = dict(s, boss=True, region=region)
                res.append(s)
            return res
    raise KeyError(region)


if __name__ == "__main__":
    import sys
    for r in sys.argv[1:] or ["rives", "champs_de_sel"]:
        for s in especes_region(r):
            print(r, "|", s["id"], "|", s["name"], "|", s["silhouette"], "|", ",".join(s["features"]), "|", s["size"], "|", "BOSS" if s["boss"] else "")
