#!/usr/bin/env python3
"""Fusionne les manifestes des modeles carte produits par les agents.

Lit art/export/carte/<domaine>/manifeste.json (liste racine ou cle 'modeles')
et ecrit :
  - art/export/carte/inventaire.json
  - docs/carte/inventaire_modeles.md
  - art/preview/carte/planche_globale.jpg

Usage : python tools/fusion_manifestes_carte.py
"""

from __future__ import annotations

import json
import re
import sys
from pathlib import Path
from typing import Any

from PIL import Image, ImageDraw, ImageFont

RACINE = Path(__file__).resolve().parent.parent
DOSSIER_CARTE = RACINE / "art" / "export" / "carte"
DOSSIER_APERCUS = RACINE / "art" / "preview" / "carte"
FICHIER_INVENTAIRE = DOSSIER_CARTE / "inventaire.json"
FICHIER_RAPPORT = RACINE / "docs" / "carte" / "inventaire_modeles.md"
FICHIER_PLANCHE = DOSSIER_APERCUS / "planche_globale.jpg"
FICHIER_BIOMES = RACINE / "src" / "shared" / "data" / "monde" / "biomes.lua"

LARGEUR_VIGNETTE = 800
LARGEUR_MAX_PLANCHE = 1600
COLONNES = 2
MARGE = 20
HAUTEUR_TITRE = 34
TAILLE_POLICE = 20
FOND = (40, 40, 40)
COULEUR_TEXTE = (235, 235, 235)


def _chemin_relatif(chemin: Path) -> str:
    return chemin.relative_to(RACINE).as_posix()


def _charger_modeles(manifeste: Path) -> list[dict[str, Any]]:
    """Accepte une liste racine ou un objet contenant la cle 'modeles'."""
    donnees = json.loads(manifeste.read_text(encoding="utf-8"))
    if isinstance(donnees, dict):
        donnees = donnees.get("modeles", [])
    if not isinstance(donnees, list):
        return []
    return [m for m in donnees if isinstance(m, dict)]


def _triangles(modele: dict[str, Any]) -> int | None:
    """'triangles' peut etre un entier ou un dictionnaire avec la cle 'total'."""
    tri = modele.get("triangles")
    if isinstance(tri, dict):
        tri = tri.get("total")
    if isinstance(tri, bool) or not isinstance(tri, (int, float)):
        return None
    return int(tri)


def inventaire() -> dict[str, Any]:
    """Charge tous les manifestes de domaine et verifie la presence des GLB."""
    domaines: dict[str, dict[str, Any]] = {}
    modeles: list[dict[str, Any]] = []

    if DOSSIER_CARTE.is_dir():
        for dossier in sorted(p for p in DOSSIER_CARTE.iterdir() if p.is_dir()):
            manifeste = dossier / "manifeste.json"
            if not manifeste.is_file():
                continue
            try:
                liste = _charger_modeles(manifeste)
            except (OSError, json.JSONDecodeError) as erreur:
                print(f"Avertissement : {manifeste} illisible ({erreur}), domaine ignore", file=sys.stderr)
                continue

            nom_domaine = dossier.name
            manquants: list[str] = []
            triangles_max: int | None = None

            for m in liste:
                entree = dict(m)
                entree["domaine"] = nom_domaine
                fichier = m.get("fichier")

                if isinstance(fichier, str) and fichier:
                    glb = dossier / fichier
                    lod_nom = m.get("lod_fichier")
                    if not (isinstance(lod_nom, str) and lod_nom):
                        lod_nom = Path(fichier).stem + "_LOD1.glb"
                    lod = dossier / lod_nom
                    entree["chemin"] = _chemin_relatif(glb)
                    entree["chemin_lod"] = _chemin_relatif(lod)
                    entree["existe"] = glb.is_file()
                    entree["lod_existe"] = lod.is_file()
                    if not entree["existe"]:
                        manquants.append(entree["chemin"])
                    if not entree["lod_existe"]:
                        manquants.append(entree["chemin_lod"])
                else:
                    entree["chemin"] = ""
                    entree["chemin_lod"] = ""
                    entree["existe"] = False
                    entree["lod_existe"] = False
                    manquants.append(f"{nom_domaine}: entree sans 'fichier' ({m.get('nom', '')})")

                tri = _triangles(m)
                if tri is not None:
                    triangles_max = tri if triangles_max is None else max(triangles_max, tri)

                modeles.append(entree)

            domaines[nom_domaine] = {
                "modeles": len(liste),
                "triangles_max": triangles_max,
                "manquants": manquants,
            }

    return {"domaines": domaines, "modeles": modeles}


def ecrire_inventaire(inv: dict[str, Any]) -> None:
    FICHIER_INVENTAIRE.parent.mkdir(parents=True, exist_ok=True)
    FICHIER_INVENTAIRE.write_text(
        json.dumps(inv, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def lire_biomes() -> list[str]:
    """Extrait les slugs 'id = "..."' de biomes.lua, dans l'ordre du fichier."""
    if not FICHIER_BIOMES.is_file():
        print(f"Avertissement : {FICHIER_BIOMES} introuvable", file=sys.stderr)
        return []
    texte = FICHIER_BIOMES.read_text(encoding="utf-8")
    return list(dict.fromkeys(re.findall(r'\bid\s*=\s*"([^"]+)"', texte)))


def ecrire_rapport(inv: dict[str, Any], biomes: list[str]) -> None:
    domaines = inv["domaines"]
    lignes = [
        "# Inventaire des modèles carte",
        "",
        "Généré par `tools/fusion_manifestes_carte.py` à partir des "
        "`art/export/carte/*/manifeste.json`. Ne pas éditer à la main.",
        "",
        "## Par domaine",
        "",
        "| Domaine | Modèles | Triangles max | Fichiers manquants |",
        "|---|---:|---:|---:|",
    ]

    total_modeles = 0
    total_manquants = 0
    tri_globaux: list[int] = []
    for nom, info in domaines.items():
        tri = info["triangles_max"]
        nb_manquants = len(info["manquants"])
        total_modeles += info["modeles"]
        total_manquants += nb_manquants
        if tri is not None:
            tri_globaux.append(tri)
        lignes.append(
            f"| {nom} | {info['modeles']} | {tri if tri is not None else '—'} | {nb_manquants} |"
        )
    tri_total = max(tri_globaux) if tri_globaux else None
    lignes.append(
        f"| **Total** | **{total_modeles}** | **{tri_total if tri_total is not None else '—'}** | **{total_manquants}** |"
    )
    lignes.append("")

    if total_manquants:
        lignes += ["### Fichiers manquants", ""]
        for nom, info in domaines.items():
            for chemin in info["manquants"]:
                lignes.append(f"- `{chemin}`")
        lignes.append("")
    else:
        lignes += ["Aucun fichier manquant.", ""]

    utilises: set[str] = set()
    for modele in inv["modeles"]:
        for b in modele.get("biomes") or []:
            utilises.add(str(b))
    couverts = [b for b in biomes if b in utilises]
    sans_modele = [b for b in biomes if b not in utilises]
    inconnus = sorted(utilises - set(biomes))

    lignes += [
        "## Couverture des biomes",
        "",
        f"- Biomes déclarés dans `src/shared/data/monde/biomes.lua` : {len(biomes)}",
        f"- Biomes couverts par au moins un modèle : {len(couverts)}",
        f"- Biomes sans aucun modèle : {len(sans_modele)}",
        "",
    ]
    if sans_modele:
        lignes += [f"- `{b}`" for b in sans_modele] + [""]
    if inconnus:
        lignes += [
            "Slugs cités par des manifestes mais absents de `biomes.lua` :",
            "",
        ] + [f"- `{b}`" for b in inconnus] + [""]

    FICHIER_RAPPORT.parent.mkdir(parents=True, exist_ok=True)
    FICHIER_RAPPORT.write_text("\n".join(lignes), encoding="utf-8")


def _police() -> Any:
    try:
        return ImageFont.load_default(size=TAILLE_POLICE)
    except TypeError:
        return ImageFont.load_default()


def _charger_vignette(chemin: Path) -> Image.Image:
    with Image.open(chemin) as img:
        rgba = img.convert("RGBA")
    fond = Image.new("RGBA", rgba.size, FOND + (255,))
    fond.alpha_composite(rgba)
    rgb = fond.convert("RGB")
    hauteur = max(1, round(rgb.height * LARGEUR_VIGNETTE / rgb.width))
    return rgb.resize((LARGEUR_VIGNETTE, hauteur), Image.Resampling.LANCZOS)


def _sauver_planche(planche: Image.Image) -> None:
    if planche.width > LARGEUR_MAX_PLANCHE:
        ratio = LARGEUR_MAX_PLANCHE / planche.width
        nouvelle_hauteur = round(planche.height * ratio)
        planche = planche.resize((LARGEUR_MAX_PLANCHE, nouvelle_hauteur), Image.Resampling.LANCZOS)
    FICHIER_PLANCHE.parent.mkdir(parents=True, exist_ok=True)
    planche.save(FICHIER_PLANCHE, "JPEG", quality=80)


def creer_planche(inv: dict[str, Any]) -> None:
    police = _police()
    domaines = [d for d in inv["domaines"] if (DOSSIER_APERCUS / f"{d}.png").is_file()]

    if not domaines:
        planche = Image.new("RGB", (LARGEUR_VIGNETTE, 200), FOND)
        draw = ImageDraw.Draw(planche)
        texte = "aucun aperçu"
        gauche, haut, droite, bas = draw.textbbox((0, 0), texte, font=police)
        draw.text(
            ((LARGEUR_VIGNETTE - (droite - gauche)) / 2, (200 - (bas - haut)) / 2),
            texte,
            fill=COULEUR_TEXTE,
            font=police,
        )
        _sauver_planche(planche)
        return

    cellules = [(d, _charger_vignette(DOSSIER_APERCUS / f"{d}.png")) for d in domaines]
    lignes = [cellules[i : i + COLONNES] for i in range(0, len(cellules), COLONNES)]
    hauteurs = [max(HAUTEUR_TITRE + v.height for _, v in ligne) for ligne in lignes]

    largeur = COLONNES * LARGEUR_VIGNETTE + (COLONNES + 1) * MARGE
    hauteur = sum(hauteurs) + (len(lignes) + 1) * MARGE
    planche = Image.new("RGB", (largeur, hauteur), FOND)
    draw = ImageDraw.Draw(planche)

    y = MARGE
    for ligne, hauteur_ligne in zip(lignes, hauteurs):
        for col, (nom, vignette) in enumerate(ligne):
            x = MARGE + col * (LARGEUR_VIGNETTE + MARGE)
            draw.text((x, y + 4), nom, fill=COULEUR_TEXTE, font=police)
            planche.paste(vignette, (x, y + HAUTEUR_TITRE))
        y += hauteur_ligne + MARGE

    _sauver_planche(planche)


def main() -> None:
    inv = inventaire()
    ecrire_inventaire(inv)
    biomes = lire_biomes()
    ecrire_rapport(inv, biomes)
    creer_planche(inv)
    print(f"{len(inv['domaines'])} domaines, {len(inv['modeles'])} modeles")
    print(f"Inventaire : {_chemin_relatif(FICHIER_INVENTAIRE)}")
    print(f"Rapport    : {_chemin_relatif(FICHIER_RAPPORT)}")
    print(f"Planche    : {_chemin_relatif(FICHIER_PLANCHE)}")


if __name__ == "__main__":
    main()
