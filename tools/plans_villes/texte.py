"""Page plan.md d'un lieu : les textes viennent de la ville, les nombres viennent du contrôle."""
import collections

import dessin

TITRES = [("pourquoi", "Pourquoi une ville ici"), ("arrivee", "L'arrivée"), ("place", "La place et sa fête"), ("quartiers", "Quartiers"),
          ("matieres", "Matières et toits"), ("porte_fermee", "La porte fermée"), ("histoire", "Chemins de l'histoire"),
          ("lumieres", "Lumière et habitants")]


def page(d, s, avis):
    t = d.get("textes", {})
    l = [f"# {d['nom']}", "", f"*{d.get('sous_titre', '')}* Plan : `plan.png` ; données : `plan.json`. Proposition, rien n'est posé ni vu dans Roblox Studio.", ""]
    for k, titre in TITRES:
        if t.get(k):
            l += [f"## {titre}", *([f"- {q}" for q in t[k]] if isinstance(t[k], list) else [t[k]]), ""]
    if d.get("services"):
        l += ["## Services", "| Service | Lot | Position | Depuis le centre |", "|---|---|---|---|"]
        lots = {q["n"]: q for q in d["lots"]}
        for k, v in d["services"].items():
            q = lots[v[0]]
            l.append(f"| {dessin.controle_nom(k)} | {q['n']} `{q['nom']}`{' (' + q['titre'] + ')' if q.get('titre') else ''} | {q['x']:.0f}, {q['z']:.0f} | {q['rx']:+.0f}, {q['rz']:+.0f} |")
        l.append("")
    l += ["## Relief à préparer par Studio"]
    g = collections.Counter(q["genre"] for q in d["relief"])
    if g["plateforme"] or g["gradin"] or g["eau_a_creuser"]:
        for q in d["relief"]:
            if q["genre"] == "eau_a_creuser":
                l.append(f"- Creuser « {q['nom']} » sur {q['profondeur']} studs, eau à {q['niveau_eau']}. {q['raison']}")
        pl = [q for q in d["relief"] if q["genre"] == "plateforme"]
        for q in pl[:7]:
            l.append(f"- Aplanir à {q['altitude']} (sol actuel {q['avant'][0]:.0f} à {q['avant'][1]:.0f}), talus {q['raccord']}. {q['raison']}")
        if len(pl) > 7:
            l.append(f"- {len(pl) - 7} autres plateformes, listées dans `relief` de `plan.json`.")
        if g["gradin"]:
            l.append(f"- {g['gradin']} banquettes le long des rues (axe, largeur et hauteurs dans `relief`).")
    else:
        l.append("- Aucun grand travail.")
    n3 = s["deniveles_plus_de_3"]
    m = f"{s['denivele_max']:.1f}".replace(".", ",")
    l.append(f"- Asseoir chaque maison à la hauteur `sol` du plan. Dénivelé le plus fort sous une maison : {m} studs" + (f" ; {n3} maisons dépassent 3 studs et demandent {d.get('calage', 'un muret du côté bas')}." if n3 else ", aucun muret à prévoir."))
    if avis:
        l.append("- Marches à construire : " + " ; ".join(a[1].split(" :")[0] for a in avis[:6]) + (f" et {len(avis) - 6} autres" if len(avis) > 6 else "") + ".")
    if d.get("arbres"):
        l += ["", "## Arbres", f"- {sum(map(len, d['arbres'].values()))} arbres placés un par un dans `arbres` (x, z, lacet, échelle), aucun dans une vue à garder ni devant une porte."]
        l += [f"- `{n}` : {len(q)}." for n, q in d["arbres"].items()]
    for o in d.get("ouvrages", []):
        if o is d["ouvrages"][0]:
            l += ["", "## Ouvrages"]
        l.append(f"- {o['nom']} : {o['genre']}, largeur {o['largeur']}. {o['note'][:1].upper() + o['note'][1:]}.")
    c = d["centre"]
    v = ", ".join(f"{q['repere']} ({q['distance'] / 1000:.1f} km)".replace(".", ",") if q["distance"] > 1500 else f"{q['repere']} ({q['distance']} studs)" for q in s["vues"])
    l += ["", "## Contrôle", f"- Centre : ({c['x']}, {c['z']}), sol à {c['altitude']:.0f}. Dans `plan.json`, `x`, `z` sont absolus ; `rx`, `rz` et `axe_rel` partent du centre.".replace(".json`, `x", ".json`, `x"), f"- {s['batiments']} bâtiments (attendu {d['fourchette_maisons'][0]} à {d['fourchette_maisons'][1]}), {s['modeles']} modèles ; le plus répété : "
          f"`{s['plus_repete'][0]}`, {s['plus_repete'][1]} fois.",
          f"- {s['rues']} rues, {s['longueur_rues']} studs. Porte à la rue : {s['porte_rue_mediane']} studs en médiane.".replace(".", ",", 1) if False else
          f"- {s['rues']} rues, {s['longueur_rues']} studs ; {100 * s['indice_grille']:.0f} % sur deux directions (60 % serait une grille).",
          f"- Repères vus de la place, avec les bâtiments du plan, sans les arbres : {v}.",
          f"- Refaire : `python tools/plans_villes/fabriquer.py {d.get('commande', d['ville'])}`.", ""]
    return "\n".join(l)
