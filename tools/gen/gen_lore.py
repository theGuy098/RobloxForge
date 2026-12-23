#!/usr/bin/env python3
"""Génère src/shared/data/MaterialLore.lua : une description française par matériau (famille, source,
région, usage, niveau). Déterministe. Sortie : ne pas modifier à la main."""
import sys
# Remplacé : les descriptions viennent désormais de tools/gen/contenu et sont écrites par
# tools/gen/gen_materiaux_uniques.py (MaterialLore1 à 3, qui passent avant les phrases de ce script).
# Relancer ce script réécrirait seulement la base générique de MaterialLore.lua : il est donc bloqué.
sys.exit("gen_lore.py est remplacé : lancez python3 tools/gen/gen_materiaux_uniques.py")
import re, os, zlib

ROOT = os.path.join(os.path.dirname(__file__), "..", "..")
src = open(os.path.join(ROOT, "src/shared/data/MaterialCatalog.lua"), encoding="utf-8").read()
rows = re.findall(r'\{\s*"([^"]+)",\s*"([^"]+)",\s*(\d+),\s*"([^"]+)",\s*"([^"]+)",\s*(false|"[^"]+"),\s*(false|"[^"]+"),?\s*\}', src)

REGION = {
    "rives": "les Rives", "champs_de_sel": "les Champs de sel", "sylve_grise": "la Sylve grise",
    "brume_noire": "la Brume noire", "col_noir": "le Col noir", "sablerune": "les Sablerune",
    "couronne_blanche": "la Couronne blanche", "cendres_vives": "les Cendres vives",
    "antique_couronne": "l'Antique Couronne",
}
SOURCE = {
    "coupe": "S'obtient en abattant des arbres.",
    "mine": "S'extrait des filons à la pioche.",
    "cueillette": "Se cueille dans la nature.",
    "champ": "Se récolte dans les champs cultivés.",
    "chasse": "Se prélève sur le gibier et les bêtes sauvages.",
    "peche": "Se pêche dans les eaux de Valdrenne.",
    "monstre": "Tombe sur les monstres vaincus.",
    "transfo": "Se fabrique à l'atelier à partir de matières brutes.",
    "commerce": "S'achète chez les marchands.",
    "coffre": "Se trouve dans les coffres, plus rarement ailleurs.",
}
# famille -> (description, usage)
FAMILY = {
    "bois": ("Un bois brut, encore couvert d'écorce.", "Se scie en planches et sert aux manches, arcs et bâtons."),
    "planche": ("Une planche rabotée, prête à l'emploi.", "Entre dans la forge des arcs, bâtons, manches et charpentes."),
    "bois_enchante": ("Un bois imprégné de magie, qui murmure au toucher.", "Donne des bâtons et arcs plus riches en puissance ; apprécié des alchimistes."),
    "minerai": ("Une roche chargée de métal.", "Se fond en lingot à la forge."),
    "metal": ("Un lingot de métal fondu et coulé.", "Base des lames, masses, fléaux et plaques d'armure."),
    "poudre": ("Une poudre fine, aux reflets étranges.", "Sert aux potions, aux teintures et aux alliages."),
    "pierre": ("Une pierre taillée dans la roche vive.", "Utile aux fondations, aux meules et à certains alliages."),
    "gemme": ("Une gemme brillante, au cœur limpide.", "Se taille pour sertir les armes et relever la rareté d'un objet forgé."),
    "herbe": ("Une herbe aux vertus connues des herboristes.", "Se broie pour les potions et les soins."),
    "fleur": ("Une fleur délicate au parfum entêtant.", "Sert aux potions, aux teintures et aux parfums."),
    "champignon": ("Un champignon des sous-bois humides.", "Entre dans les ragoûts et les potions."),
    "cereale": ("Un grain doré, base de la table de Valdrenne.", "Se moud en farine pour le pain et les pâtisseries."),
    "fibre": ("Une fibre souple, à filer.", "Se file en fil, puis se tisse en tissu."),
    "tissu": ("Un tissu solide, tissé à la main.", "Sert aux robes, capuches et sandales d'armure légère."),
    "legume": ("Un légume frais du potager.", "Se cuisine en plats qui rendent de la vie."),
    "fruit": ("Un fruit mûr, sucré et juteux.", "Se mange cru, en tarte ou se presse en élixir."),
    "condiment": ("Un assaisonnement qui relève tous les plats.", "Améliore les plats et certaines potions."),
    "viande": ("Une pièce de viande, à cuire avant de la manger.", "Se cuisine en plats consistants qui rendent de la vie."),
    "cuir": ("Un cuir tanné, souple et résistant.", "Sert aux coiffes, vestes et bottes d'armure intermédiaire."),
    "fourrure": ("Une fourrure épaisse, chaude au toucher.", "Sert aux vêtements et aux doublures d'armure."),
    "os": ("Un os solide, nettoyé et poli.", "Se travaille en armes, ornements et poudres alchimiques."),
    "griffe": ("Une griffe acérée, arrachée à une bête.", "Sert aux ornements, aux dagues et aux potions de force."),
    "plume": ("Une plume légère aux belles couleurs.", "Garnit les flèches et décore les coiffes."),
    "trophee": ("Un trophée rare, preuve d'une chasse héroïque.", "Se vend cher ou se transforme en objet d'exception."),
    "poisson": ("Un poisson frais, aux écailles luisantes.", "Se cuisine en plats qui rendent de la vie."),
    "monstre": ("Une dépouille de monstre, étrange et encore chaude.", "Sert à l'alchimie et à la forge des objets d'exception."),
    "essence": ("Une essence concentrée, pleine de pouvoir.", "Relève la rareté d'un objet forgé et nourrit les potions."),
    "reactif": ("Un réactif volatil, à manier avec précaution.", "Base des potions et des élixirs."),
}
TIER = ["", "commun et facile à trouver", "courant dans sa région", "assez recherché", "de bonne qualité",
        "de qualité supérieure", "rare dans ces contrées", "très recherché", "d'une qualité exceptionnelle"]

def lua_str(t):
    return '"' + t.replace("\\", "\\\\").replace('"', '\\"') + '"'

out = ["--!strict",
       "-- GÉNÉRÉ par tools/gen/gen_lore.py : ne pas modifier à la main.",
       "-- Description de chaque matériau (famille, provenance, usage, qualité).", "",
       "local lore: { [string]: string } = {"]
for (mid, fam, lvl, name, source, region, animal) in rows:
    d, use = FAMILY.get(fam, ("Un matériau de Valdrenne.", "Sert à l'artisanat."))
    parts = [name + ". " + d]
    parts.append(SOURCE.get(source, ""))
    if region != "false":
        parts.append("Provenance : " + REGION.get(region.strip('"'), region.strip('"')) + ".")
    t = TIER[max(1, min(8, int(lvl)))]
    parts.append(f"Niveau {lvl} : {t}.")
    parts.append(use)
    out.append(f"\t{mid} = {lua_str(' '.join(p for p in parts if p))},")
out.append("}\n\nreturn lore\n")
open(os.path.join(ROOT, "src/shared/data/MaterialLore.lua"), "w", encoding="utf-8").write("\n".join(out))
print(len(rows), "descriptions")
