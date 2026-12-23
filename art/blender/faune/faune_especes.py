"""Registre des 37 especes de faune : famille, proportions, robe, lot de livraison.

Les donnees de jeu (niveaux, poids...) restent dans src/shared/data/WildlifeData.lua ; ici, seulement l'apparence.
"""
import os
import re

import faune_familles as F
import faune_familles2 as G
import faune_robes

LUA = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..", "..", "src", "shared", "data", "WildlifeData.lua")

# Echelle du jeu : studs par metre de l'animal reel. Un humain de 5 studs (1,7 m) donnerait 2,9 ; les animaux sont
# gardes a environ 80 % du reel pour rester maniables, et les tres petits sont grossis (boost) pour rester visibles.
STUDS_PAR_METRE = 2.3

# Tons neutres communs
SOMBRE = (52, 40, 36)
CORNE = (226, 214, 188)


def _lire():
    with open(LUA, encoding="utf-8") as f:
        text = "\n".join(line for line in f.read().split("\n") if not line.lstrip().startswith("--"))
    text = text[text.index("species = {") + len("species = "):]
    tokens = re.findall(r'"[^"]*"|-?\d+(?:\.\d+)?|\w+|[{}=,]', text)
    pos = 0

    def value():
        nonlocal pos
        tok = tokens[pos]
        pos += 1
        if tok == "{":
            items, fields = [], {}
            while tokens[pos] != "}":
                if tokens[pos + 1] == "=":
                    key = tokens[pos]
                    pos += 2
                    fields[key] = value()
                else:
                    items.append(value())
                if tokens[pos] == ",":
                    pos += 1
            pos += 1
            return fields if fields else items
        if tok.startswith('"'):
            return tok[1:-1]
        if tok in ("true", "false"):
            return tok == "true"
        return float(tok)

    return value()


# id court -> famille, constructeur, parametres, lot, boost d'echelle
REGISTRE = {}


def ajouter(court, famille, fabrique, params, lot, boost=1.0):
    REGISTRE[court] = dict(famille=famille, fabrique=fabrique, params=params, lot=lot, boost=boost)


# Lot 1 : les 12 premieres especes
ajouter("lapin", "lagomorphes", F.lagomorphe, F.LAPIN, 1, boost=1.25)
ajouter("lievre", "lagomorphes", F.lagomorphe, F.LIEVRE, 1, boost=1.1)
ajouter("cerf", "cervides", F.mammifere, F.CERF, 1)
ajouter("biche", "cervides", F.mammifere, F.BICHE, 1)
ajouter("sanglier", "suides", F.mammifere, F.SANGLIER, 1)
ajouter("renard", "canides", F.mammifere, F.RENARD, 1, boost=1.1)
ajouter("mouton", "ovins", F.mammifere, F.MOUTON, 2)
ajouter("aurochs", "bovins", F.mammifere, F.AUROCHS, 2)
ajouter("ecureuil", "rongeurs", F.mammifere, F.ECUREUIL, 2, boost=1.5)
ajouter("canard", "palmipedes", F.oiseau, F.CANARD, 2, boost=1.2)
ajouter("faisan", "gallinaces", F.oiseau, F.FAISAN, 2, boost=1.1)
ajouter("mouette", "larides", F.oiseau, F.MOUETTE, 2, boost=1.5)

# Lots 3 a 7 : les 25 autres especes (generateur de la famille : faune_familles2)
M, O = F.mammifere, F.oiseau
ajouter("chevre", "caprins", M, G.CHEVRE, 3, boost=1.1)
ajouter("mouflon", "caprins", M, G.MOUFLON, 3)
ajouter("bouquetin", "caprins", M, G.BOUQUETIN, 3)
ajouter("daim", "cervides", M, G.DAIM, 3)
ajouter("elan", "cervides", M, G.ELAN, 3)
ajouter("bison", "bovins", M, G.BISON, 4)
ajouter("cheval", "equides", M, G.CHEVAL, 4)
ajouter("loup", "canides", M, G.LOUP, 4, boost=1.1)
ajouter("ours", "ursides", M, G.OURS, 4)
ajouter("blaireau", "mustelides", M, G.BLAIREAU, 4, boost=1.3)
ajouter("lynx", "felins", M, G.LYNX, 5, boost=1.1)
ajouter("puma", "felins", M, G.PUMA, 5)
ajouter("perdrix", "gallinaces", O, G.PERDRIX, 5, boost=1.5)
ajouter("oie", "palmipedes", O, G.OIE, 5)
ajouter("dinde", "gallinaces", O, G.DINDE, 5)
ajouter("pigeon", "colombides", O, G.PIGEON, 6, boost=1.6)
ajouter("corbeau", "corvides", O, G.CORBEAU, 6, boost=1.6)
ajouter("hibou", "strigides", O, G.HIBOU, 6, boost=1.6)
ajouter("buse", "rapaces", O, G.BUSE, 6, boost=1.4)
ajouter("faucon", "rapaces", O, G.FAUCON, 6, boost=1.5)
ajouter("aigle", "rapaces", O, G.AIGLE, 7, boost=1.2)
ajouter("vautour", "rapaces", O, G.VAUTOUR, 7, boost=1.1)
ajouter("heron", "echassiers", O, G.HERON, 7, boost=1.3)
ajouter("grue", "echassiers", O, G.GRUE, 7, boost=1.2)
ajouter("cigogne", "echassiers", O, G.CIGOGNE, 7, boost=1.2)


def palette(data):
    return faune_robes.palette(data["id"][len("faune_"):])


def liste(lot=None, ids=None):
    donnees = {e["id"]: e for e in _lire()}
    out = []
    for court, r in REGISTRE.items():
        ident = "faune_" + court
        if ids is not None and court not in ids and ident not in ids:
            continue
        if lot is not None and ids is None and r["lot"] != lot:
            continue
        d = donnees[ident]
        out.append(dict(id=ident, court=court, famille=r["famille"], data=d, k=STUDS_PAR_METRE * r["boost"]))
    return out


def construire(spec):
    r = REGISTRE[spec["court"]]
    return r["fabrique"](spec, palette(spec["data"]), r["params"])
