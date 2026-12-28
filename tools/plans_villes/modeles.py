"""Catalogue des modèles posables : emprise au sol, hauteur, porte et état, lus dans les manifestes.

Repère d'un modèle ici : celui de Roblox, façade vers +z (Blender : z du jeu = -y). `etat` :
  pret        livré par Atelier au niveau attendu (PRÊT dans suivi_3d.json, ou lot de repères et de mobilier)
  a_corriger  livré, mais le contrôle ou le regard n'est pas fini
  ancien      version simple d'avant la refonte : le nom et l'emprise servent, le modèle est à refaire
  a_faire     n'existe pas : proposé par un plan (fiche dans tools/plans_villes/villes/<ville>.py)
"""
import dataclasses
import functools
import json
import math
import pathlib

RACINE = pathlib.Path(__file__).resolve().parents[2]
CARTE = RACINE / "art/export/carte"
ANCIENS = {"archi_a", "archi_b"}


@dataclasses.dataclass(frozen=True)
class Modele:
    nom: str
    x0: float
    x1: float
    z0: float  # arrière
    z1: float  # façade
    h: float
    porte: tuple  # (x, z) dans le repère du modèle
    etat: str
    source: str
    visitable: bool = False
    avant: str = "+z"
    mitoyen: bool = False
    fiche: tuple = ()  # role, description, priorité (modèles à faire)
    contour: tuple = ()  # emprise ronde ou découpée : points (x, z) ; vide = rectangle
    murs: tuple = ()  # (x0, x1, z0, z1) des murs seuls, sans jardin ni débords (`emprise_sol` du manifeste)
    raccords: tuple = ()  # (x, hauteur, z) : bouts de terrasse où se branche une passerelle

    @property
    def largeur(self):
        return self.x1 - self.x0

    @property
    def profondeur(self):
        return self.z1 - self.z0

    def coins(self, x, z, lacet, marge=0.0):
        t = math.radians(lacet)
        c, s = math.cos(t), math.sin(t)
        if self.contour:
            k = 1 + marge / max(1.0, min(self.largeur, self.profondeur) / 2)
            return [(x + a * k * c + b * k * s, z - a * k * s + b * k * c) for a, b in self.contour]
        return [(x + a * c + b * s, z - a * s + b * c) for a, b in
                ((self.x0 - marge, self.z0 - marge), (self.x1 + marge, self.z0 - marge),
                 (self.x1 + marge, self.z1 + marge), (self.x0 - marge, self.z1 + marge))]

    def monde(self, x, z, lacet, p):
        t = math.radians(lacet)
        c, s = math.cos(t), math.sin(t)
        return x + p[0] * c + p[1] * s, z - p[0] * s + p[1] * c


def rond(rx, rz=None, n=16):
    return tuple((round(rx * math.cos(2 * math.pi * i / n), 1), round((rz or rx) * math.sin(2 * math.pi * i / n), 1)) for i in range(n))


# Repères creux : l'emprise du manifeste compte branches et racines, voici ce qui bloque vraiment le sol.
CONTOURS = {"souche_noyee": rond(108, 108, 20), "yourte_nomade_a": rond(9), "yourte_nomade_b": rond(11)}


def _emprise(m):
    e, t = m.get("emprise"), m.get("taille")
    if isinstance(e, list) and len(e) == 4:
        return e[0], e[2], -e[3], -e[1]
    if isinstance(e, dict) and "min" in e:
        return e["min"][0], e["max"][0], -e["max"][1], -e["min"][1]
    if isinstance(e, dict) and "x" in e:
        return e["x"][0], e["x"][1], -e["y"][1], -e["y"][0]
    if m.get("bbox_min"):
        a, b = m["bbox_min"][0], m["bbox_min"][1]
        return a, a + t[0], -(b + t[1]), -b
    return -t[0] / 2, t[0] / 2, -t[1] / 2, t[1] / 2


def _porte(m, x0, x1, z1):
    q = m.get("portes") or m.get("porte")
    if isinstance(q, list) and q and isinstance(q[0], dict):
        q = next((p for p in q if p.get("nom") in ("porte", "baie_centrale", "entree")), q[0])
    if isinstance(q, dict):
        q = q.get("position") or q.get("pos")
    if isinstance(q, list) and len(q) >= 2 and all(isinstance(v, (int, float)) for v in q[:2]):
        return round(q[0], 1), round(-q[1], 1)
    return round((x0 + x1) / 2, 1), round(z1, 1)


def _suivi():
    etats = {}
    f = RACINE / "docs/chantiers/suivi_3d.json"
    for lot in json.loads(f.read_text(encoding="utf-8")):
        for n in lot["modeles"]:
            etats.setdefault((lot["domaine"], n), lot["statut"])
    return etats


def _centrer(e, porte):
    """Origine au coin (anciens modules sur grille) : on ramène au centre, comme le reste."""
    cx, cz = (e[0] + e[1]) / 2, (e[2] + e[3]) / 2
    return (e[0] - cx, e[1] - cx, e[2] - cz, e[3] - cz), (porte[0] - cx, porte[1] - cz)


def _raccord(q):
    """Deux écritures dans les manifestes : {"position": [x, y, z]} ou [x, y, z]. Rend (x, hauteur, z du jeu)."""
    x, y, z = q["position"] if isinstance(q, dict) else q
    return x, z, -y


@functools.lru_cache(None)
def catalogue():
    r, suivi = {}, _suivi()
    for f in sorted(CARTE.glob("*/manifeste.json")):
        domaine = f.parent.name
        d = json.loads(f.read_text(encoding="utf-8"))
        for m in d["modeles"]:
            if not m.get("taille"):
                continue
            e = _emprise(m)
            p = _porte(m, e[0], e[1], e[3])
            if domaine in ANCIENS:
                e, p = _centrer(e, p)
            s = suivi.get((domaine, m["nom"]))
            etat = "ancien" if domaine in ANCIENS else "a_corriger" if s and s != "PRÊT" else "pret"
            r[m["nom"]] = Modele(m["nom"], *(round(v, 1) for v in e), round(m["taille"][2], 1), p, etat, f"carte/{domaine}",
                                 bool(m.get("visitable")), mitoyen=m["nom"].startswith("mareval_maison"),
                                 murs=(m["emprise_sol"]["min"][0], m["emprise_sol"]["max"][0], -m["emprise_sol"]["max"][1], -m["emprise_sol"]["min"][1]) if m.get("emprise_sol") else (),
                                 contour=CONTOURS.get(m["nom"], ()),
                                 raccords=tuple(_raccord(q) for q in m.get("raccords") or ()))
    f = RACINE / "art/export/premium/mobilier_premium/manifeste.json"
    for m in json.loads(f.read_text(encoding="utf-8"))["modeles"]:
        x0, x1, y0, y1, _, h = m["bbox"]
        r.setdefault(m["nom"], Modele(m["nom"], x0, x1, -y1, -y0, h, ((x0 + x1) / 2, -y0), "pret", "premium/mobilier_premium"))
    f = RACINE / "art/export/premium/villes/ville.json"
    for m in json.loads(f.read_text(encoding="utf-8"))["batiments"]:
        w, d = m["emprise"]
        # Leur façade regarde -z : on les décrit retournés, et le plan l'écrit (`avant_modele`).
        r[m["id"]] = Modele(m["id"], -w / 2, w / 2, -d / 2, d / 2, m["hauteur"], (-m["porte"][0], d / 2), "a_corriger",
                            "premium/villes", avant="-z", mitoyen=m["type"] != "isole",
                            fiche=(m["style"], m["type"], m["fonction"]))
    return r


def proposer(nom, largeur, profondeur, hauteur, role, description, priorite="P2", porte=None, mitoyen=False, visitable=False, ronde=False):
    """Fiche d'un modèle à faire ; emprise centrée, porte au milieu de la façade sauf avis contraire."""
    return Modele(nom, -largeur / 2, largeur / 2, -profondeur / 2, profondeur / 2, hauteur,
                  porte or (0.0, profondeur / 2), "a_faire", "à fabriquer", visitable, mitoyen=mitoyen,
                  fiche=(role, description, priorite), contour=rond(largeur / 2, profondeur / 2) if ronde else ())


if __name__ == "__main__":
    import collections
    c = catalogue()
    print(len(c), collections.Counter(m.etat for m in c.values()))
    for n in ("forge_haldren", "maison_du_four", "mareval_maison_5_tilda", "brasillon_forge_kolven", "steppes_yourte", "ville_001",
              "vigile_maison_soins_lunne", "arbre_aux_rubans", "souche_noyee"):
        print(c[n])
