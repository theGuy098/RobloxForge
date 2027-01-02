"""Contrôle docs/reprise/POSE_DES_VILLES.md : fichiers cités, préfixes, bibliothèques, dossiers, annulation.

    python3 tools/carte/verifier_pose_villes.py        (bibliothèque standard seulement)
"""
import json
import pathlib
import re

R = pathlib.Path(__file__).resolve().parents[2]
doc = (R / "docs/reprise/POSE_DES_VILLES.md").read_text(encoding="utf-8")
POSE = R / "art/export/envoi/pose"
fautes = []

# 1. Fichiers cités (les .rbxm « à produire » ne sont pas exigés).
cites = set(re.findall(r"(?:docs|tools|art)/[\w./-]+\.(?:md|py|luau)", doc))
fautes += [f"fichier cité absent : {f}" for f in sorted(cites) if not (R / f).exists()]
lots = {"anm": 2, "dnf": 8, "vgl": 3, "slv": 8, "brs": 6, "crq": 7, "crx": 6, "cnt": 8, "flc": 8, "rte": 2, "hautepine": 7}
noms = [f"{p}_{k}" for p, n in lots.items() for k in range(1, n + 1)]
noms += [f"brm_{k}" for k in (2, 3, 4, 6, 10)] + ["hautepine_arbres"]
fautes += [f"maillages absents : {n}" for n in noms if not (POSE / f"{n}_maillages.glb").exists()]
for r in re.findall(r"`(rte_(?:route|porte|corniche)\w*)`", doc):
    if not (R / f"docs/plans_routes/{r}/poser.luau").exists():
        fautes.append(f"route absente : {r}")

# 2. Chaque pose : un dossier sous Workspace.Carte et une bibliothèque à elle.
villes = {"anse": "poser", "dernier_feu": "poser", "brechemoulin": "brm_poser", "vigile": "poser", "selvent": "poser",
          "brasillon": "poser", "croquevase": "poser", "cruxmont": "poser", "cantelame": "poser",
          "feuillancre": "poser", "hautepine": "poser"}
dossiers, bibs = {}, {}
for v, f in villes.items():
    t = (R / f"docs/plans_villes/{v}/{f}.luau").read_text(encoding="utf-8")
    bib = set(re.findall(r'"(Modeles\w+)"', t))
    d = set(re.findall(r'dossier = "([\w.]+)"', t)) | set(re.findall(r'local BIB, NOM = "\w+", "(\w+)"', t))
    d |= set(re.findall(r'FindFirstChild\("Carte"\)[^\n]*\n[^\n]*FindFirstChild\("(\w+)"\)', t))
    d |= set(re.findall(r'Carte:FindFirstChild\("(\w+)"\)', t))
    if len(bib) != 1 or len(d) != 1:
        fautes.append(f"{v} : bibliothèque {bib}, dossier {d}")
        continue
    bibs.setdefault(bib.pop(), []).append(v)
    dossiers.setdefault(d.pop(), []).append(v)
    # 3. Le terrain n'est jamais aplani (sauf Hautépine, annoncée) : chaque pose garde le sol.
    poses = [x for x in t.split("\n") if re.match(r"^[A-Za-z]\w* -?[\d.]+ -?[\d.]+ -?[\d.]+ .*(cle|y)=", x)]
    if v != "hautepine" and any("sol=garder" not in x for x in poses):
        fautes.append(f"{v} : des poses aplanissent le terrain")
    # 4. Rien d'autre n'est détruit : aucun Destroy sur Carte entière, ni sur le dossier d'une autre ville.
    if re.search(r"\b(carte|Carte)\s*:\s*(Destroy|ClearAllChildren)\(", t):
        fautes.append(f"{v} : détruit tout Workspace.Carte")
fautes += [f"bibliothèque partagée : {k} {v}" for k, v in bibs.items() if len(v) > 1]
fautes += [f"dossier partagé : {k} {v}" for k, v in dossiers.items() if len(v) > 1]
if {"Cote", "ValDAube", "Routes"} & set(dossiers):
    fautes.append("une ville écrit dans un dossier déjà pris (Cote, ValDAube, Routes)")

# 5. Numéros de lots : un nom, un seul contenu d'envoi (deux préfixes ne se recouvrent pas).
vu = {}
for p in [*lots, "brm", "nord"]:
    for f in POSE.glob(f"{p}_*_maillages.json"):
        if f.name in vu:
            fautes.append(f"préfixe ambigu : {f.name} ({vu[f.name]}, {p})")
        vu[f.name] = p

print("dossiers :", ", ".join(sorted(dossiers)))
print("bibliothèques :", ", ".join(sorted(bibs)))
print(f"{len(cites)} fichiers cités, {len(noms)} envois de maillages vérifiés")
print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
raise SystemExit(1 if fautes else 0)
