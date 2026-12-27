"""Écrit les données Luau des monstres des fiches prêts (docs/monstres/suivi_bestiaire.json), au format déjà lu par Studio :
art/export/bestiaire/studio/{rigs_bestiaire,couleurs_bestiaire,styles_bestiaire,effets_bestiaire}.lua. Usage : python3 tools/monstres/gen_rigs_bestiaire.py"""
import json
import os

R = os.path.abspath(os.path.join(os.path.dirname(__file__), "..", ".."))
B = R + "/art/export/bestiaire"


def lua(x, n=0):
    t, u = "\t" * n, "\t" * (n + 1)
    if isinstance(x, bool):
        return "true" if x else "false"
    if isinstance(x, (int, float)):
        return f"{x:g}" if isinstance(x, int) else f"{round(x, 4):.6g}"
    if isinstance(x, str):
        return json.dumps(x, ensure_ascii=False)
    if isinstance(x, list):
        s = "{ " + ", ".join(lua(v, n) for v in x) + " }"
        return s if len(s) < 100 and "\n" not in s else "{\n" + "".join(f"{u}{lua(v, n + 1)},\n" for v in x) + t + "}"
    return "{\n" + "".join(f"{u}{k} = {lua(v, n + 1)},\n" for k, v in x.items()) + t + "}"


def blender(p):
    """Repère du jeu -> repère de Blender, comme rigs_fiches.lua."""
    return [round(-p[0], 4) + 0.0, round(p[2], 4), round(p[1], 4)]


def main():
    prets = sorted(x["id"] for x in json.load(open(R + "/docs/monstres/suivi_bestiaire.json", encoding="utf-8")))
    rigs, coul, styles, effets = {}, {}, {}, {}
    for i in prets:
        r = json.load(open(f"{B}/{i}/rig.json", encoding="utf-8"))
        j = json.load(open(f"{B}/{i}/jeu.json", encoding="utf-8"))["style"]
        parties, c = {}, {}
        for p in r["pieces"]:
            parties.setdefault(p["articulation"], {})[p["role"]] = blender(p["centre"])
            c[p["role"]] = [round(v / 255, 4) for v in p["couleur"]] + ["Neon", 0] if "couleur" in p else [1, 1, 1, "SmoothPlastic", 0]
        rigs[i] = {"morphotype": r["morphotype"], "hauteur": r["hauteur"], "style": j["m1"], "allure": j["allure"],
                   "squelette": [[a["nom"], a["parent"]] for a in r["articulations"] if a["parent"]],
                   "pivots": {a["nom"]: blender(a["pivot"]) for a in r["articulations"]}, "parties": parties}
        coul[i], styles[i] = c, j
        effets.update(json.load(open(f"{B}/{i}/effets.json", encoding="utf-8")))
    os.makedirs(B + "/studio", exist_ok=True)
    for f, d, quoi in (("rigs_bestiaire", rigs, "Articulations et maillages, comme rigs_fiches.lua, plus `squelette` (articulations ajoutées comprises). 1 unité = 1 stud."),
                       ("couleurs_bestiaire", coul, "Comme rigs_fiches_couleurs.lua. Rôle `peau` : blanc, car la couleur vient de TextureID."),
                       ("styles_bestiaire", styles, "Comme data/monstres/styles : geste du coup, allure, cône, charge."),
                       ("effets_bestiaire", effets, "Comme data/MonsterVfx.lua. `joint` : articulation d'attache ; `repere` : instant d'impact.")):
        with open(f"{B}/studio/{f}.lua", "w", encoding="utf-8") as g:
            g.write(f"--!nocheck\n-- Généré par tools/monstres/gen_rigs_bestiaire.py : ne pas modifier à la main. {len(prets)} monstres.\n-- {quoi}\nreturn {lua(d)}\n")
    print(len(prets), "monstres écrits dans", B + "/studio")


if __name__ == "__main__":
    main()
