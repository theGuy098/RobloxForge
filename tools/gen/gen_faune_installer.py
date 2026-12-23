"""Embarque les donnees du manifeste de la faune dans tools/studio/installer_faune.luau (entre les reperes
`>>> donnees generees` et `<<< fin des donnees generees`). A relancer apres chaque rendu de lot :
    python tools/gen/gen_faune_installer.py
"""
import json
import os

ROOT = os.path.dirname(os.path.abspath(__file__))
MANIFESTE = os.path.join(ROOT, "..", "..", "art", "export", "faune", "manifeste.json")
CIBLE = os.path.join(ROOT, "..", "studio", "installer_faune.luau")
DEBUT = "-- >>> donnees generees par tools/monstres/faune_blender.py : ne pas modifier a la main\n"
FIN = "-- <<< fin des donnees generees\n"


def vec(v):
    return "{ %s }" % ", ".join(("%g" % round(x, 4)) for x in v)


def main():
    with open(MANIFESTE, encoding="utf-8") as f:
        man = json.load(f)
    out = ["local ESPECES: { [string]: any } = {\n"]
    for ident in sorted(man):
        m = man[ident]
        if not m.get("fichier", "").startswith("lot_"):
            continue
        roles, pieces = {}, {}
        for nom, piece in m["pieces"].items():
            roles[piece["role"]] = piece["rgb"]
            pieces.setdefault(piece["art"], {})[piece["role"]] = piece["center"]
        out.append('\t%s = {\n\t\tmorpho = "%s",\n\t\tdx = %g,\n\t\th = %g,\n' % (ident, m["morphotype"], m["decalage_x_dans_le_fichier"], m["hauteur"]))
        out.append("\t\tp = {\n")
        for art, pos in m["pivots"].items():
            out.append("\t\t\t%s = %s,\n" % (art, vec(pos)))
        out.append("\t\t},\n\t\tc = {\n")
        for role, rgb in sorted(roles.items()):
            out.append("\t\t\t%s = { %d, %d, %d },\n" % (role, *rgb))
        out.append("\t\t},\n\t\tm = {\n")
        for art in sorted(pieces):
            out.append("\t\t\t%s = {\n" % art)
            for role in sorted(pieces[art]):
                out.append("\t\t\t\t%s = %s,\n" % (role, vec(pieces[art][role])))
            out.append("\t\t\t},\n")
        out.append("\t\t},\n\t},\n")
    out.append("}\n")
    with open(CIBLE, encoding="utf-8") as f:
        src = f.read()
    a, b = src.index(DEBUT) + len(DEBUT), src.index(FIN)
    with open(CIBLE, "w", encoding="utf-8", newline="\n") as f:
        f.write(src[:a] + "".join(out) + src[b:])
    print("installer_faune.luau :", sum(1 for k in man if man[k].get("fichier", "").startswith("lot_")), "especes")


main()
