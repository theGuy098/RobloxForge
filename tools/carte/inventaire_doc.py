"""Écrit docs/refonte/INVENTAIRE_MODELES.md depuis docs/refonte/INVENTAIRE_MODELES.json (rejouable, après inventaire.py).

    python tools/carte/inventaire_doc.py
"""
import collections
import json
import pathlib

RACINE = pathlib.Path(__file__).resolve().parents[2]
JSON = RACINE / "docs/refonte/INVENTAIRE_MODELES.json"
MD = RACINE / "docs/refonte/INVENTAIRE_MODELES.md"
MODELES = {"arbre", "buisson", "plante", "rocher", "batiment", "interieur", "mobilier", "pont", "ruine", "grand_repere", "port", "porte"}
ORDRE_REGIONS = ["Val d'Aube", "Marches Sylvestres", "Côte des Brisants", "Steppes d'Ocre", "Mer de Sable", "Basses-Fanges",
                 "Terres de Braise", "Couronne Blanche", "Verte Démesure", "Confins Brisés", "toutes régions"]
NOMS_FAMILLE = {"arbre": "arbres", "buisson": "buissons", "plante": "plantes", "rocher": "rochers", "batiment": "bâtiments",
                "interieur": "intérieurs", "mobilier": "mobilier", "pont": "ponts", "ruine": "ruines", "grand_repere": "grands repères",
                "port": "ports", "porte": "portes"}


def dossier(x):
    c = x["chemin"].split("/")
    return "/".join(c[:-1][-2:]) if len(c) > 2 else x["chemin"]


def liste(xs, limite=14):
    noms = sorted({x["nom"] for x in xs})
    if len(noms) <= limite:
        return ", ".join(f"`{n}`" for n in noms)
    return ", ".join(f"`{n}`" for n in noms[:limite]) + f" … (+{len(noms) - limite})"


def main():
    d = json.loads(JSON.read_text(encoding="utf-8"))["modeles"]
    mod = [x for x in d if x["famille"] in MODELES]
    d = [x for x in d if not (x["famille"] == "arbre" and any(k in x["nom"] for k in ("moulin", "bambou", "_pot", "ile", "fulgurite")))]
    A = [x for x in mod if x["classe"] == "A"]
    regs = lambda x: x["region"] if isinstance(x["region"], list) else [x["region"]]
    o = []
    w = o.append
    w("# Inventaire des modèles (27 décembre 2026)\n")
    w("Source : `docs/refonte/INVENTAIRE_MODELES.json`, produit par `python tools/carte/inventaire.py` (rejouable, lecture seule) ; ce texte par `tools/carte/inventaire_doc.py`. "
      f"{len(d)} lignes lues sur le dépôt local et sur `origin/main`, `origin/phase-0/setup`, `origin/studio` et `origin/claude/gifted-faraday-yd9n2b` "
      "(les trois dernières ont la même liste de modèles que le dossier local ; `main` et `gifted-faraday` n'en ont que moins, aucun modèle n'existe seulement sur une branche).\n")
    w("**Notes** : A = 8 et plus (à poser tout de suite), B = 6 à 7,5 (de loin ou retouché), C = 5,5 et moins (ne pas utiliser, rien n'est supprimé). "
      "Les notes viennent des planches `art/preview/**` et des captures `docs/captures/**` ouvertes le 27/12, modèle par modèle quand la planche le montre, sinon par série ; "
      "la colonne `remarque` du JSON dit sur quoi chaque note repose. Un modèle « À CORRIGER » dans `SUIVI_3D.md` est plafonné à 7,5. "
      "« Déjà posé » = le nom est cité dans le code de pose, les plans ou les données (`tools/studio`, `src`, `tools/carte`, `docs/refonte/donnees`) : indice, pas lecture de Studio.\n")

    w("## Chiffres\n")
    c = collections.Counter((x["famille"], x["classe"]) for x in d)
    w("| Famille | A | B | C | non noté |\n|---|---|---|---|---|")
    for f in sorted({k[0] for k in c}):
        if f in ("son", "texture"):
            w(f"| {f} | | | | {sum(c[(f, k)] for k in 'ABC?-')} |")
        else:
            w(f"| {f} | {c[(f, 'A')]} | {c[(f, 'B')]} | {c[(f, 'C')]} | {c[(f, '?')]} |")
    w("")

    # ARBRES ET BUISSONS
    w("## 1. Arbres et buissons, région par région\n")
    w("**Les seuls arbres A sont les 12 essences de la série v3 « petites feuilles »** (`art/export/vegetation/arbres_lot1-3.glb`, moyen + loin, sans version proche ni os) : érable, chêne, châtaignier, orme, hêtre, frêne, bouleau, saule, cerisier, pommier, noyer, peuplier. "
      "Ils sont déjà posés au Val d'Aube. Tout le reste est B ou C : aucun arbre A pour les autres régions. Les arbres B se posent de loin ou se retouchent ; les C sont à écarter.\n")
    w("| Région | Meilleur arbre disponible | Classe | Buissons | Remarque |\n|---|---|---|---|---|")
    for r in ORDRE_REGIONS:
        ar = sorted([x for x in d if x["famille"] == "arbre" and r in regs(x) and x["classe"] in "AB" and "nouveaut" not in x["chemin"]],
                    key=lambda x: -(x["note"] or 0))
        bu = sorted([x for x in d if x["famille"] == "buisson" and r in regs(x) and x["classe"] in "AB"], key=lambda x: -(x["note"] or 0))
        if not ar and not bu:
            continue
        a = ar[0]["classe"] if ar else "-"
        tops = [x for x in ar if x["note"] == ar[0]["note"]] if ar else []
        w(f"| {r} | {liste(tops, 8) if tops else 'aucun'} | {a} ({ar[0]['note'] if ar else ''}) | {len(bu)} B (`{dossier(bu[0])}`) | {ar[0]['remarque'][:90] if ar else ''} |")
    w("\n**À ne pas utiliser (C)** : " + "; ".join(
        f"`{k}` ({n})" for k, n in collections.Counter(
            "/".join(x["chemin"].split("/")[:4]) if "nature_premium" in x["chemin"] or "arbres_premium" in x["chemin"] else "/".join(x["chemin"].split("/")[:3])
            for x in d if x["famille"] in ("arbre", "buisson") and x["classe"] == "C").most_common()) + ". "
      "Ce sont les arbres d'origine en boules de feuillage, les essais `nature_premium` et les pilotes `essai_*`.\n")

    # A PAR REGION ET VILLE
    w("## 2. Modèles A prêts à poser, par région et par ville\n")
    w("« Où le mettre » est la colonne `ou_mettre` du JSON (ville, route ou repère de `docs/refonte/donnees/carte_orrevane.json`). "
      "*(non posé)* = aucune citation dans le code de pose ; *(en ligne)* = id Roblox trouvé.\n")
    for r in ORDRE_REGIONS:
        xs = [x for x in A if r in regs(x) and x["famille"] not in ("arbre", "buisson")]
        if not xs:
            continue
        w(f"### {r}\n")
        par_lieu = collections.defaultdict(list)
        for x in xs:
            par_lieu[x["ou_mettre"] or "à décider"].append(x)
        for lieu, ys in sorted(par_lieu.items()):
            bits = []
            for fam in ("batiment", "interieur", "porte", "mobilier", "pont", "port", "ruine", "grand_repere", "rocher", "plante"):
                zs = [y for y in ys if y["famille"] == fam]
                if zs:
                    nonpose = [z for z in zs if not z["pose"]]
                    bits.append(f"{NOMS_FAMILLE[fam]} {len(zs)} ({len(nonpose)} non posés) : {liste(zs, 6)}")
            dos = sorted({dossier(y) for y in ys})
            w(f"- **{lieu}** ({', '.join('`' + z + '`' for z in dos[:3])}) : " + " ; ".join(bits))
        w("")

    # MANQUE
    w("## 3. Ce qui manque vraiment (liste pour Atelier)\n")
    pas_a = lambda fam, reg: not [x for x in A if x["famille"] == fam and reg in regs(x)]
    sans = [r for r in ORDRE_REGIONS[:-1] if pas_a("arbre", r)]
    w("- **Arbres A** : aucun pour " + ", ".join(sans) + " (Val d'Aube et Marches Sylvestres ont les 12 feuillus v3).")
    w("- **Buissons A** : seulement les haies du Val d'Aube (`haie_*`, `val_daube_champs`) ; aucun arbuste ni fleur sauvage A (meilleur : `buissons_a/b/c`, 7 à 7,5).")
    w("""
Autres manques, vus sur les planches :
- **Villes sans maisons A** : Croquevase (Basses-Fanges), Selvent (Steppes), Cantelame (Mer de Sable), Feuillancre (Verte Démesure), Dernier-Feu : seulement `archi_b` en B (blocs colorés) ; Auréval hors immeubles `premium/villes/ville_*` ; Hautépine au-delà de la scierie et du pavillon.
- **Ponts** : peu de A (`pont_basalte`, `pont_grille`, `pont_casse*`, `pont_festival`, `pont_midi`) pour 18 routes ; aucun pont de pierre ou à péage A, pas de pont de lianes, de radeau ni de gué.
- **Rochers A** : aucun (tous B, sans texture) ; falaises et blocs de relief pour couvrir 10 régions.
- **Herbes, fleurs, roseaux, nénuphars A** : seule `herbe.glb` (herbe v3, non posée) ; pas de plantes aquatiques ni de fleurs de prairie au niveau des arbres v3.
- **Conifères, palmiers, arbres de givre, arbres de jungle, mangrove** au niveau de la v3 ; arbres de braise brûlés.
- **Ruines, tombes, épaves** : bonnes silhouettes en B, rien d'A ; pas de bornes de route ni de relais sur les 18 routes au niveau des villes.
- **Intérieurs** : A seulement pour Val d'Aube, Brèchemoulin, Mareval, Vigile, Brasillon/Cruxmont ; rien pour les autres villes.
""")

    # DOUBLONS
    w("## 4. Doublons\n")
    cnt = collections.defaultdict(list)
    for x in mod:
        cnt[x["nom"].lower()].append(x)
    dup = {k: v for k, v in cnt.items() if len({y["chemin"] for y in v}) > 1}
    w(f"{len(dup)} noms apparaissent dans plusieurs fichiers (liste dans le JSON, champ `nom`). Les plus utiles à trancher :\n")
    for k, v in sorted(dup.items(), key=lambda kv: -len(kv[1]))[:12]:
        w(f"- `{k}` : " + ", ".join(f"`{dossier(y)}` ({y['classe']})" for y in v[:5]))
    w("""- **Arbres** : trois générations pour les mêmes essences (chêne, érable, frêne, bouleau, orme, noyer, pommier, saule, peuplier, cerisier) : v3 (A, à garder), `arbres_premium` v1 (B, à retirer là où la v3 existe), `art/export/Arbre_*.glb` et `art/export/arbres/` (C), plus `carte/arbres_a..d` (B, essences en plus : marronnier, aulne, charme, baobab…).
- **Bâtiments** : `art/export/carte/val_daube_village` et `archi_*` ne se recoupent pas ; `Immeuble_*`, `Maison_bourgeoise`, `Cathedrale` etc. à la racine de `art/export` sont les anciens modèles, remplacés par `carte/*` et `premium/villes`.
""")

    # OUBLIES
    w("## 5. Modèles A oubliés (non posés, non cités) et où ils serviraient\n")
    oub = [x for x in A if not x["pose"] and x["famille"] in MODELES and "nouveaut" not in x["chemin"]]
    par = collections.defaultdict(list)
    for x in oub:
        par[(x["ou_mettre"] or "à décider", dossier(x))].append(x)
    w(f"{len(oub)} modèles A sans citation dans le code de pose. Regroupés par dossier :\n")
    w("| Où ils serviraient | Dossier | Nombre | Exemples |\n|---|---|---|---|")
    for (lieu, dos), ys in sorted(par.items(), key=lambda kv: -len(kv[1]))[:40]:
        w(f"| {lieu} | `{dos}` | {len(ys)} | {liste(ys, 5)} |")
    w("""
Trois grands bâtiments du créateur (`nouveautés à intégrer/batiments/`) : Bibliothèque (700, -2600), Tour de la Guilde (-3800, -5400), Cathédrale (9500, -16500) ; kits de 184 à 238 pièces chacun, déjà comptés en A, à poser par l'agent des villes concernées.
""")
    MD.write_text("\n".join(o) + "\n", encoding="utf-8")
    print("écrit", MD, len("\n".join(o)), "caractères")


if __name__ == "__main__":
    main()
