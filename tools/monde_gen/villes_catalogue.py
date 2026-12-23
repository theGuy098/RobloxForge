"""Convertit art/export/premium/villes/<famille>.json en src/shared/data/VilleCatalogue.lua.
Usage : python tools/monde_gen/villes_catalogue.py   (à relancer à chaque nouveau lot, puis villes_apercu.py)
Une famille sans fichier JSON reçoit des emprises d'EXEMPLE (exemple = true) : la pose dans Studio les refuse."""
import json, pathlib, random, re, struct

RACINE = pathlib.Path(__file__).resolve().parents[2]
SOURCE = RACINE / "art/export/premium/villes"
SORTIE = RACINE / "src/shared/data/VilleCatalogue.lua"
FAMILLES = ("village", "campagne", "ville")
# Rôle dans le plan, d'après les mots trouvés dans id, type et fonction. Le premier trouvé gagne.
ROLES = (
    ("moulin", "moulin"), ("grange", "grange"), ("puits", "puits"), ("lavoir", "lavoir"),
    ("cloture", "accessoire"), ("clôture", "accessoire"), ("champ", "accessoire"),
    ("public", "public"), ("boutique", "boutique"), ("echoppe", "boutique"), ("échoppe", "boutique"),
    ("ferme", "ferme"), ("manoir", "manoir"), ("ermitage", "ermitage"),
)


def role(b):
    if b.get("fonction") not in (None, "immeuble"):
        return "public"
    texte = " ".join(str(b.get(k, "")) for k in ("id", "type", "fonction", "role", "style")).lower()
    for mot, nom in ROLES:
        if mot in texte:
            return nom
    # Le rez-de-chaussée commerçant d'un immeuble (« rdc ») en fait une boutique pour le plan.
    if re.search("boutique|taverne|atelier|echoppe", str(b.get("rdc", "")).lower()):
        return "boutique"
    return "maison"


def exemples(famille):
    r = random.Random("orrevane-" + famille)
    sortie = []

    def ajoute(nom, n, larg, prof, haut, tris):
        for _ in range(n):
            sortie.append({
                "id": f"{famille}_ex{len(sortie) + 1:03d}", "style": r.choice(("cote", "bocage", "pierre")), "type": nom,
                "emprise": [r.choice(larg), r.choice(prof)], "hauteur": r.randint(*haut),
                "triangles": tris, "triangles_loin": 100, "quartiers": [],
            })

    if famille == "village":
        ajoute("maison", 80, (16, 20, 24, 28), (16, 20, 24), (18, 32), 850)
        ajoute("boutique", 16, (20, 24), (20, 24), (22, 32), 900)
        ajoute("grange", 10, (24, 28, 32), (20, 24), (22, 28), 800)
        ajoute("moulin", 4, (20, 24), (20, 24), (44, 52), 1500)
        ajoute("puits", 3, (8,), (8,), (9, 11), 200)
        ajoute("lavoir", 2, (20,), (12,), (10, 12), 400)
    else:
        ajoute("ferme", 30, (28, 32, 36), (20, 24, 28), (24, 34), 1150)
        ajoute("chalet", 30, (20, 24, 28), (20, 24), (22, 32), 1100)
        ajoute("manoir", 6, (36, 40), (28, 32), (36, 46), 1900)
    return sortie


def boites(famille, brut):
    """Boîtes des noeuds <id> et <id>_loin lues dans les GLB : {nom: (min, max)}, repère local du GLB."""
    sortie = {}
    for fichier in sorted({b.get("fichier") for b in brut if b.get("fichier")}):
        octets = (SOURCE / fichier).read_bytes()
        g = json.loads(octets[20:20 + struct.unpack("<I", octets[12:16])[0]])
        for noeud in g["nodes"]:
            if noeud.get("name", "").startswith(famille + "_"):
                lo, hi = [1e9] * 3, [-1e9] * 3
                for n in [noeud] + [g["nodes"][i] for i in noeud.get("children", [])]:
                    t = n.get("translation", [0, 0, 0]) if n is not noeud else [0, 0, 0]
                    for p in g["meshes"][n["mesh"]]["primitives"] if "mesh" in n else []:
                        a = g["accessors"][p["attributes"]["POSITION"]]
                        lo = [min(lo[i], a["min"][i] + t[i]) for i in range(3)]
                        hi = [max(hi[i], a["max"][i] + t[i]) for i in range(3)]
                if hi[0] > -1e9:
                    sortie[noeud["name"]] = (lo, hi)
    return sortie


def centre(boite, avant_z):
    """Centre de la boîte dans le repère de pose (façade vers -Z). L'import fait un demi-tour : x et z changent de signe ;
    un GLB encore exporté avec l'avant à -Z est retourné à la pose, d'où le signe opposé."""
    if boite is None:
        return [0, 0, 0]
    c = [(a + b) / 2 for a, b in zip(*boite)]
    s = -1 if avant_z else 1
    return [round(s * c[0], 2), round(c[1], 2), round(s * c[2], 2)]


def avant_a_plus_z(brut, bts):
    """Le GLB a-t-il l'avant à +Z (règle du 22 décembre) ? Déduit du centre des murs annoncé par le JSON, sinon supposé."""
    for b in brut:
        pieces = b.get("pieces")
        m, boite = pieces.get("Murs") if isinstance(pieces, dict) else None, bts.get(b["id"])
        if isinstance(m, dict) and boite and abs(m["centre"][2]) > 0.5:
            return (boite[0][2] + boite[1][2]) * m["centre"][2] < 0
    return True


def emprise(b, famille, bts, retourner):
    """Place réelle au sol, centrée sur le pivot : l'emprise des murs plus les avant-toits et annexes. En ville, les
    étages peuvent dépasser au-dessus de la rue (« avant »), et les côtés mitoyens se touchent."""
    w, d = b["emprise"]
    debord = b.get("debord") or {}
    if famille == "ville":
        return w + 2 * max(debord.get("gauche", 0), debord.get("droite", 0)), d
    boite = bts.get(b["id"])
    if boite:
        w, d = max(w, 2 * max(-boite[0][0], boite[1][0])), max(d, 2 * max(-boite[0][2], boite[1][2]))
    return round(w, 1), round(d, 1)


def lua(v):
    if isinstance(v, bool):
        return "true" if v else "false"
    if isinstance(v, (int, float)):
        return f"{v:g}"
    if isinstance(v, list):
        return "{ " + ", ".join(lua(x) for x in v) + " }" if v else "{}"
    return json.dumps(v, ensure_ascii=False)


def main():
    lignes, compte = [], {}
    for famille in FAMILLES:
        fichier = SOURCE / f"{famille}.json"
        vrai = fichier.exists()
        brut = json.loads(fichier.read_text(encoding="utf8")) if vrai else exemples(famille)
        brut = brut["batiments"] if isinstance(brut, dict) else brut
        bts = boites(famille, brut)
        plus_z = avant_a_plus_z(brut, bts)
        if vrai:
            absents = [b["id"] for b in brut if b["id"] not in bts or b["id"] + "_loin" not in bts]
            print(famille, "avant du GLB à", "+Z" if plus_z else "-Z (ancien lot : retourné à la pose)", "| sans boîte :", absents[:5])
        for b in brut:
            porte, debord = b.get("porte") or [0, 0, 0], b.get("debord") or {}
            if isinstance(porte, dict):
                porte = [porte.get("x", 0)]
            w, d = emprise(b, famille, bts, not plus_z)
            champs = {
                "id": b["id"], "famille": famille, "style": b.get("style", ""), "role": role(b),
                "w": w, "d": d, "h": round(b["hauteur"], 1),
                "tris": b.get("triangles") or b.get("triangles_proche") or 900, "loin": b.get("triangles_loin", 120),
                "porte": round(porte[0], 2), "avant": round(debord.get("avant", 0), 2),
                "pose": b["type"] if b.get("type") in ("mitoyen", "angle") else "isole",
                "libre": -1 if b.get("cotes_mitoyens") == ["+X"] else 1, "exemple": not vrai,
                "retourner": not plus_z, "c": centre(bts.get(b["id"]), plus_z), "cl": centre(bts.get(b["id"] + "_loin"), plus_z),
            }
            lignes.append("\t{ " + ", ".join(f"{k} = {lua(v)}" for k, v in champs.items()) + " },")
        compte[famille] = f"{sum(1 for l in lignes if f'famille = {json.dumps(famille)}' in l)}{'' if vrai else ' (exemples)'}"
    SORTIE.write_text(
        "--!strict\n-- stylua: ignore start\n-- GÉNÉRÉ par tools/monde_gen/villes_catalogue.py : ne pas modifier à la main.\n"
        "-- w, d : emprise (studs) ; h : hauteur ; tris, loin : triangles des versions proche et lointaine ;\n"
        "-- c, cl : centre de la boîte englobante, proche et lointaine ; retourner : ancien GLB, avant à l'envers ;\n"
        "-- pose : mitoyen, angle (carrefour) ou isole ; libre : pignon ouvert d'un angle (1 : +X, -1 : -X) ;\n"
        "-- porte : X local de la porte ; avant : débord des étages au-dessus de la rue ; exemple : emprise provisoire.\n\n"
        "export type Modele = {\n\tid: string,\n\tfamille: string,\n\tstyle: string,\n\trole: string,\n\tw: number,\n\td: number,\n"
        "\th: number,\n\ttris: number,\n\tloin: number,\n\tporte: number,\n\tavant: number,\n\tpose: string,\n\tlibre: number,\n"
        "\texemple: boolean,\n\tretourner: boolean,\n\tc: { number },\n\tcl: { number },\n}\n\nlocal VilleCatalogue: { Modele } = {\n"
        + "\n".join(lignes) + "\n}\n\nreturn VilleCatalogue\n", encoding="utf8", newline="\n")
    print(compte)


if __name__ == "__main__":
    main()
