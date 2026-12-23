#!/usr/bin/env python3
"""Génère tools/gen/contenu/existants.json : forme 3D, couleurs, stats, rareté, usages et provenance
des matériaux déjà présents dans le catalogue (tools/gen/contenu/inventaire.json).

Les noms, couleurs, formes et provenances viennent des tables écrites ci-dessous ; les règles par famille
les assemblent. Les identifiants ne changent jamais (sauvegardes des joueurs).
Relancer : python3 tools/gen/fiches_existants.py"""
import collections, json, pathlib, re, sys, unicodedata, zlib

R = pathlib.Path(__file__).resolve().parents[2]
C = R / "tools/gen/contenu"
SORTIE = C / "existants.json"
INV = json.loads((C / "inventaire.json").read_text(encoding="utf-8"))


def rgb(h):
    return [int(h[i:i + 2], 16) for i in (0, 2, 4)]


def cols(s):
    return [rgb(h) for h in s.split()]


def mix(a, b, t):
    return [max(0, min(255, round(x + (y - x) * t))) for x, y in zip(a, b)]


def clair(c, f):
    return mix(c, [255, 255, 255], f) if f >= 0 else mix(c, [0, 0, 0], -f)


def h(ident, n):
    return zlib.crc32(ident.encode()) % n


def borne(v, a, b):
    return max(a, min(b, v))


def de(nom):
    """« de » ou « d' » devant un nom (h aspiré : héron, hibou, hérisson, haricot...)."""
    n = nom.lower()
    if n.startswith(("héron", "hibou", "hérisson", "haricot", "hêtre", "houe", "yack")):
        return "de " + nom
    voy = "aàâeéèêiîoôuûœh"
    return ("d'" if n[0] in voy else "de ") + nom


def cap(t):
    return t[0].upper() + t[1:]


def P(variante=1, long=1.0, epais=1.0, detail=0.5, lueur=False):
    return {"variante": int(borne(variante, 1, 4)), "long": round(borne(long, 0.6, 1.6), 2),
            "epais": round(borne(epais, 0.6, 1.5), 2), "detail": round(borne(detail, 0, 1), 2), "lueur": bool(lueur)}


RANG = ["commun", "rare", "epique", "legendaire"]


def rar(n):
    return RANG[borne(n, 0, 3)]


def stats(base, niveau, rarete, ident):
    """base = (dureté, tranchant, souplesse, conduction, vitalité). Le niveau et la rareté relèvent les valeurs."""
    r = RANG.index(rarete)
    noms = ("durete", "tranchant", "souplesse", "conduction", "vitalite")
    out = {}
    for i, (k, v) in enumerate(zip(noms, base)):
        if v == 0:
            out[k] = 0
            continue
        f = 1 + 0.045 * (niveau - 1) + 0.07 * r
        if k == "souplesse":
            f = 1 + 0.01 * (niveau - 1)
        out[k] = int(borne(round(v * f + h(ident + k, 7) - 3), 0, 100))
    return out


def fiche(nom, forme, couleurs, params, rarete, element, base, poids, usages, provenance):
    return dict(nom=nom, forme=forme, couleurs=couleurs, params=params, rarete=rarete, element=element,
                base=base, poids=poids, usages=usages.split(), provenance=provenance.replace(" .", "."))


# ============================================================ Régions
# clé : (adjectif, teinte, accent, lumière, variante, long, épais, lieu, ville, élément)
REG = {
    "rives": ("des rives", "5f8a86", "3fb8b0", 0.02, 1, 1.00, 1.00,
              "sur les pentes battues par les embruns au-dessus des falaises de Mareval", "Mareval", "eau"),
    "champs_de_sel": ("des salines", "d8d2c4", "f4f1e8", 0.14, 2, 0.84, 1.12,
                      "en bordure des salines et des vieux moulins des Champs de Sel", "Brèchemoulin", "terre"),
    "sylve_grise": ("de la sylve grise", "7d877a", "9fb58c", -0.06, 3, 1.18, 0.92,
                    "sous le couvert brumeux de la Sylve Grise", "Hautépine", "nature"),
    "brume_noire": ("des brumes", "4d4660", "8a6fb0", -0.20, 4, 1.10, 0.80,
                    "dans les tourbières noyées de Brume-Noire", "Croquevase", "poison"),
    "col_noir": ("du col noir", "3d4552", "9aa8bc", -0.30, 1, 0.76, 1.28,
                 "sur les flancs rocailleux du Col Noir, près des anciennes galeries", "Cruxmont", "vent"),
    "sablerune": ("des sables runiques", "c89a55", "37c6c0", 0.06, 2, 1.32, 0.72,
                  "autour des oasis du désert de verre de Sablerune", "Cantelame", "arcane"),
    "couronne_blanche": ("de la couronne blanche", "c4d8ea", "e9f6ff", 0.26, 3, 0.92, 0.88,
                         "au bord des plateaux gelés de la Couronne Blanche", "Vigile-sur-Neige", "givre"),
    "cendres_vives": ("des cendres vives", "8a3f2c", "ff7a2a", -0.14, 4, 0.68, 1.42,
                      "sur les anciennes coulées des Cendres Vives", "Brasillon", "feu"),
    "antique_couronne": ("de l'antique couronne", "b09a5e", "f0cd62", 0.00, 2, 1.45, 1.22,
                         "parmi les ruines envahies de l'Antique Couronne", "Auréval", "lumiere"),
}


def teinte(c, region, force):
    t = REG[region]
    return clair(mix(c, rgb(t[1]), force), t[3] * 0.7)


def preg(region, variante=0, long=1.0, epais=1.0, detail=0.5, lueur=False):
    t = REG[region]
    return P((t[4] - 1 + variante) % 4 + 1, t[5] * long, t[6] * epais, detail, lueur)


# ============================================================ Bois
# essence : (écorce, bois de cœur, long, épais, variante, détail, dureté, poids, station)
ARBRES = {
    "chêne": ("5d4a38 b08756 8a6238", 1.00, 1.25, 0, .80, 62, 3.0, "à l'orée des bois, sur les sols profonds"),
    "frêne": ("8d8a80 dcc9a0 b59f74", 1.20, 0.95, 1, .45, 55, 2.6, "en lisière fraîche, le long des ruisseaux"),
    "bouleau": ("e4e0d6 d9bc8c 2f2c2a", 1.15, 0.78, 2, .35, 36, 2.2, "en taillis clair sur les terrains repris par la friche"),
    "épicéa": ("7a5240 e6cda0 a8704a", 1.30, 0.90, 3, .55, 34, 1.8, "dans les futaies serrées exposées au nord"),
    "saule": ("7f7a55 d6b98e a89a62", 0.90, 1.10, 1, .60, 26, 1.7, "les pieds dans l'eau, au bord des mares"),
    "orme": ("6b5a4a a9714c 7c4c34", 1.05, 1.15, 2, .70, 54, 2.7, "dans les haies anciennes qui bordent les chemins"),
    "hêtre": ("9c9890 d8a878 bd8a5e", 1.10, 1.20, 0, .20, 60, 2.9, "au cœur des hêtraies, là où rien ne pousse au sol"),
    "if": ("7a3f34 c9713f ead9a8", 0.85, 1.05, 3, .90, 66, 2.8, "sur les vieux talus et près des sanctuaires abandonnés"),
    "cèdre": ("8a5a44 c07a58 8c4a36", 1.25, 1.30, 0, .65, 46, 2.3, "en grands sujets isolés sur les crêtes"),
    "noyer": ("4a3a30 6e4a32 b08a62", 0.95, 1.18, 1, .75, 58, 2.8, "près des fermes abandonnées, en bordure de champ"),
    "érable": ("8b7362 e8cfa4 c4643a", 1.00, 0.88, 2, .50, 57, 2.6, "dans les vallons ensoleillés, et donne une sève sucrée"),
    "pin": ("9a5c3c e2b272 6d3c26", 1.35, 0.98, 1, .85, 38, 2.0, "en pinèdes sèches sur les sols pauvres"),
    "peuplier": ("a3a58c ece0bd c2b48e", 1.45, 0.75, 0, .25, 24, 1.6, "en rideaux droits au bord des rivières"),
    "tilleul": ("8a7c66 efdcb4 cbb084", 1.02, 0.96, 3, .15, 28, 1.7, "au milieu des clairières et des places de village"),
    "mélèze": ("8e5238 d08f52 f0c470", 1.28, 1.02, 2, .70, 48, 2.4, "sur les versants froids et dégagés"),
    "charme": ("76786e d9cdb0 8f9080", 0.82, 0.92, 0, .95, 68, 3.1, "dans les taillis denses, au tronc souvent tors"),
}
SLUGS = {}


def slug(t):
    t = unicodedata.normalize("NFD", t.lower())
    t = "".join(c for c in t if unicodedata.category(c) != "Mn")
    return re.sub(r"[^a-z0-9]+", "_", t).strip("_")


for t_ in ARBRES:
    SLUGS[slug(t_)] = t_
RARETE_BOIS = {"if": 1, "noyer": 1, "cèdre": 1}
ELEM_BOIS = {"cendres_vives": "feu", "couronne_blanche": "givre"}


def arbre_de(ident):
    return next(SLUGS[s] for s in sorted(SLUGS, key=len, reverse=True) if f"_de_{s}_" in ident + "_")


ENCH = {  # région : (adjectif, teinte du bois, lueur, phrase)
    "rives": ("marin", "3f8f9a", "7ff0e6", "le sel et les marées ont imprégné ses fibres"),
    "champs_de_sel": ("cristallisé", "c9d6da", "ffd9ee", "des cristaux de sel ont poussé dans ses veines"),
    "sylve_grise": ("murmurant", "6f8468", "c8f27a", "il bruisse encore quand on colle l'oreille contre le tronc"),
    "brume_noire": ("spectral", "55506e", "b48cff", "il paraît à demi effacé quand la brume tombe"),
    "col_noir": ("givré", "6e8fb4", "a8e4ff", "le gel ne fond jamais sur son écorce"),
    "sablerune": ("runique", "b88a48", "3fffd8", "des signes courent sous son écorce"),
    "couronne_blanche": ("lumineux", "dfe6e0", "fff3a0", "son cœur éclaire la neige la nuit"),
    "cendres_vives": ("ardent", "7a2e20", "ff6a1a", "il couve comme une braise sans jamais se consumer"),
    "antique_couronne": ("ancestral", "8a7440", "ffcf4a", "il pousse depuis avant la Rupture"),
}


def bois(x):
    r, fam = x["region"], x["famille"]
    a = arbre_de(x["id"])
    ec, coeur, ac = cols(ARBRES[a][0])
    _, lo, ep, va, det, dur, poids, hab = ARBRES[a]
    lv = x["niveau"]
    base = (dur, 4, 100 - dur, 25 + dur // 5, 0)
    if fam == "bois_enchante":
        adj, tb, lu, ph = ENCH[r]
        rarete = rar(2 if r in ("couronne_blanche", "cendres_vives", "antique_couronne") else 1)
        return fiche(f"Bois {de(a)} {adj}", "bois_enchante",
                     [mix(ec, rgb(tb), .55), mix(coeur, rgb(tb), .40), rgb(lu)],
                     preg(r, va, lo, ep, .45 + det / 2, True), rarete, REG[r][9],
                     (dur, 6, 100 - dur, 70, 8), round(poids * .9, 2), "enchantement forge alchimie",
                     f"Abattu avec précaution {REG[r][7]}, sur de rares sujets : {ph}.")
    rang = RARETE_BOIS.get(a, 0) + (1 if lv >= 7 else 0)
    elem = ELEM_BOIS.get(r, "nature" if a in ("chêne", "saule", "if") else None)
    if fam == "bois":
        return fiche(f"Bois {de(a)} {REG[r][0]}", "buche",
                     [teinte(ec, r, .32), teinte(coeur, r, .18), mix(ac, rgb(REG[r][2]), .55)],
                     preg(r, va, lo, ep, det), rar(rang), elem, base, poids, "forge decoration commerce",
                     f"Se coupe à la hache {REG[r][7]} . {'Cet' if a[0] in 'aeiouéè' else 'Ce'} {a} pousse {hab}.")
    return fiche(f"Planche {de(a)} {REG[r][0]}", "planche",
                 [teinte(coeur, r, .30), teinte(mix(coeur, ec, .6), r, .22), mix(ac, rgb(REG[r][2]), .60)],
                 preg(r, va, lo, ep * .9, det * .8 + .1), rar(rang), elem, (dur + 4, 6, 90 - dur, 22 + dur // 5, 0),
                 round(poids * .6, 2), "forge decoration commerce",
                 f"Sciée et rabotée à la scierie de {REG[r][8]} à partir de grumes {de(a)} abattues {REG[r][7]}.")


# ============================================================ Métaux
# métal : (roche, métal pur, éclat, rang, dureté, conduction, poids, élément, gisement)
METAUX = {
    "fer": ("6e655e a4745a d0c4b8", "8f9296 b8bcc0 5a5d62", 0, 55, 40, 4.5, "terre", "Extrait à la pioche des filons rouillés à ciel ouvert, au pied des carrières."),
    "cuivre": ("66584c c8703c 4fae8c", "c06c3e e8986a 7a3c22", 0, 35, 85, 4.8, None, "Repéré aux traînées vert-de-gris sur la roche, dans les galeries peu profondes."),
    "étain": ("5c5a58 b9bcb4 8a7a62", "c4c8c6 e6eae6 8e9290", 0, 22, 50, 4.0, None, "Se trouve en grains sombres dans les sables des ruisseaux et les filons de granit."),
    "zinc": ("77736a a8b6bc 5e6870", "9fb0b8 ccdbe0 66747c", 0, 30, 52, 3.9, None, "Tiré de poches grisâtres dans les bancs calcaires des vieilles mines."),
    "plomb": ("55534f 6c7486 b4b8c4", "5c6272 8a90a0 363a46", 0, 18, 15, 7.0, "terre", "Gît en cubes lourds et ternes au fond des galeries humides."),
    "bronze": ("6a5440 b08442 7c9a6a", "a8763a d6a45e 6c4a22", 0, 52, 55, 4.9, None, "Récupéré dans les gisements mêlés de cuivre et d'étain, ou sur les statues effondrées."),
    "argent": ("4f4c4a d8dde4 9aa0ac", "d4d8de f8faff 969ca8", 1, 34, 92, 5.0, "lumiere", "Court en fils clairs dans le quartz des galeries profondes du Col Noir."),
    "nickel": ("646058 b4b49a 7a9a70", "b0ae98 d8d6bc 74725e", 0, 58, 38, 4.6, None, "Se détache de veines verdâtres que les mineurs prenaient jadis pour du cuivre gâté."),
    "cobalt": ("504c58 4a62b8 c46a9a", "3c5aa8 6e90e0 243668", 1, 62, 48, 4.7, "eau", "Signalé par des fleurs roses sur la pierre, dans les failles fraîches de la montagne."),
    "or": ("7c7468 e8b830 fff0a0", "e8b22c ffd860 a8761a", 1, 25, 80, 8.5, "lumiere", "Se ramasse en paillettes dans les rivières ou en veines dans le quartz blanc."),
    "titane": ("4c4846 8a8690 c0b8d0", "8e8c96 bab6c8 5a5862", 1, 78, 25, 3.2, None, "Extrait à grand-peine des sables noirs compactés sous les plateaux."),
    "platine": ("6c6a66 e2e4da b8b49c", "dcded2 fbfcf4 a4a694", 1, 56, 70, 9.0, "lumiere", "Trié grain par grain dans les alluvions des torrents les plus froids."),
    "mithril": ("46505a a8e0ec e8ffff", "a4d4e4 e4fcff 5c8ea8", 2, 86, 95, 2.0, "arcane", "Filon très profond sous le Col Noir, qui luit faiblement quand on éteint la lanterne."),
    "orichalque": ("5a463c e8884a ffd27a", "d97c46 ffb070 8c4424", 2, 82, 90, 5.5, "arcane", "Affleure seulement près des fondations englouties de l'Antique Couronne."),
    "adamantite": ("2e2c34 5a3c6c b07ad0", "4a3a5c 7c64a0 221a2e", 2, 97, 30, 6.8, "terre", "Arraché à une gangue presque incassable, aux niveaux que peu de mineurs atteignent."),
    "obsidienne": ("26222a 4a3a58 9a7cb8", "2c2834 5c5070 120f18", 2, 74, 40, 3.6, "feu", "Cassée dans les coulées vitrifiées des Cendres Vives, loin des fumerolles."),
    "astralium": ("22263e 6a78d8 f4e8ff", "5a62c8 a8b4ff 2a2c6a", 3, 90, 98, 3.0, "lumiere", "Tombé du ciel : on le déterre au fond de cratères vitrifiés, après les nuits d'étoiles filantes."),
    "sang-de-dragon": ("2c1c1a b01c20 ff6a3c", "8c1a22 d8343a 4a0a10", 3, 93, 88, 6.2, "sang", "Veine rouge et tiède, dans les os de pierre ensevelis sous les Cendres Vives."),
}
METSLUG = {slug(k): k for k in METAUX}
ALLIAGES = {  # clé : (nom, couleurs, rang, dureté, conduction, poids, élément, variante, long, épais, phrase)
    "acier": ("Lingot d'acier", "7c838c aab2bc 484e58", 0, 68, 35, 4.6, None, 2, 1.0, 1.0, "Affiné à la forge en brûlant le fer avec du charbon de bois."),
    "acier_trempe": ("Lingot d'acier trempé", "5e6a7c 8fa4c4 c89a50", 0, 76, 34, 4.6, None, 3, 1.1, 0.95, "Acier chauffé puis plongé dans l'eau par un forgeron qui surveille les couleurs de revenu."),
    "laiton": ("Lingot de laiton", "c8a446 ecd274 8a6c24", 0, 40, 60, 4.7, None, 1, 0.9, 1.05, "Fondu au creuset en alliant le cuivre et le zinc."),
    "electrum": ("Lingot d'électrum", "d8cc7c f6eeb0 9c9048", 1, 30, 88, 7.0, "lumiere", 4, 0.95, 0.9, "Coulé d'un mélange naturel d'or et d'argent, réglé à la balance par les orfèvres."),
    "acier_noir": ("Lingot d'acier noir", "2e3036 565a66 8a5a44", 1, 82, 30, 4.8, "ombre", 3, 1.2, 1.1, "Acier bruni à l'huile et au noir de fumée dans les forges de Cruxmont."),
    "acier_runique": ("Lingot d'acier runique", "4a5464 7686a0 54e0ff", 2, 84, 80, 4.7, "arcane", 4, 1.25, 1.0, "Frappé de runes pendant la coulée par un maître forgeron de la Guilde des Enclumes."),
    "alliage_d_aube": ("Lingot d'alliage d'aube", "e8c0a0 fff0d8 ff9a8a", 3, 80, 86, 4.0, "lumiere", 2, 1.3, 0.85, "Fondu au lever du jour, seul moment où les métaux acceptent de se lier."),
    "alliage_de_braise": ("Lingot d'alliage de braise", "5a2a22 a8482a ffb030", 2, 85, 60, 5.2, "feu", 1, 0.8, 1.35, "Obtenu dans les fours de Brasillon, chauffés directement sur la lave."),
}


def metal_de(ident):
    if ident in ("fer_brut", "lingot_fer"):
        return "fer"
    return METSLUG.get(re.sub(r"^.*?(?:minerai|lingot|poudre)_(?:minerai|lingot|poudre)_(?:de|d)_", "", ident))


def metaux(x):
    i, fam = x["id"], x["famille"]
    idx = list(METAUX)
    if fam == "metal" and i.startswith("lingot_lingot_d") and metal_de(i) is None:
        k = i[len("lingot_lingot_"):]
        k = k[2:] if k.startswith("d_") else k[3:]
        nom, c, rg, dur, cond, poids, el, va, lo, ep, ph = ALLIAGES[k]
        return fiche(nom, "lingot", cols(c), P(va, lo, ep, .3 + .2 * rg, rg >= 2), rar(rg), el,
                     (dur, 20, 45 - rg * 5, cond, 0), poids, "forge commerce", ph)
    m = metal_de(i)
    min_, pur, rg, dur, cond, poids, el, gis = METAUX[m]
    n = idx.index(m)
    va, lo, ep = n % 4 + 1, 0.82 + (n * 7 % 9) * 0.07, 0.8 + (n * 5 % 8) * 0.08
    if i == "fer_brut":
        return fiche("Fer brut", "minerai", cols("7a706a 8c5a44 b0a498"), P(3, .9, .9, .3), "commun", "terre",
                     (45, 8, 20, 30, 0), 4.2, "forge commerce",
                     "Ramassé sur les filons de surface près de Mareval, où le rocher rouille à la pluie.")
    if i == "lingot_fer":
        return fiche("Lingot de fer", "lingot", cols("84868a aeb0b4 6a4a38"), P(1, .85, .9, .25), "commun", "terre",
                     (54, 18, 40, 38, 0), 4.4, "forge commerce",
                     "Coulé à la forge de Maître Haldren à partir de fer brut débarrassé de ses scories.")
    if fam == "minerai":
        return fiche(f"Minerai {de(m)}", "minerai", cols(min_), P(va, lo, ep, .4 + rg * .2, rg >= 2), rar(rg), el,
                     (dur - 10, 6, 15, cond * 2 // 3, 0), round(poids * .95, 2), "forge commerce", gis)
    if fam == "metal":
        nom = "Lingot de fer affiné" if m == "fer" else f"Lingot {de(m)}"
        return fiche(nom, "lingot", cols(pur), P((n + 1) % 4 + 1, lo, ep, .2 + rg * .25, rg >= 2), rar(rg), el,
                     (dur, 18 + rg * 6, 48 - dur // 4, cond, 0), poids, "forge commerce decoration",
                     f"Obtenu à l'atelier en fondant le minerai {de(m)} au creuset, puis coulé en moule.")
    c = cols(pur)
    return fiche(f"Poudre {de(m)}", "poudre_tas", [c[0], c[1], rgb(min_.split()[2])],
                 P((n + 2) % 4 + 1, lo * .95, ep, .5 + rg * .15, rg >= 2), rar(rg), el,
                 (8, 0, 5, cond, 0), round(poids * .12, 2), "alchimie forge decoration",
                 f"Broyée au pilon d'atelier à partir de chutes {de(m)}, puis tamisée au fin.")


# ============================================================ Pierres
# (roche, grain, accent, variante, long, épais, détail, dureté, poids, rang, élément, gisement)
PIERRES = {
    "granit": ("a89a94 d8ccc4 4a4446", 1, 1.0, 1.1, .7, 80, 6.0, 0, "terre", "Débité au coin dans les chaos rocheux des landes hautes."),
    "marbre": ("e8e6e0 f8f7f4 8a8c96", 2, 1.1, 1.0, .35, 55, 6.0, 1, None, "Scié dans les carrières blanches qui ont bâti Auréval."),
    "ardoise": ("4c5660 6a7682 2e343c", 3, 1.3, .65, .6, 40, 4.5, 0, None, "Se délite en feuillets sur les talus pentus, à coups de ciseau."),
    "calcaire": ("d6ccb0 e8e0c8 a89c7c", 4, .9, 1.15, .3, 35, 4.8, 0, "terre", "Taillé dans les falaises claires au-dessus des Rives de Mareval."),
    "basalte": ("3a3a3e 55555c 202024", 1, 1.35, .85, .45, 72, 6.2, 0, "feu", "Cassé dans les orgues de lave refroidie, en prismes réguliers."),
    "grès": ("c89866 e0b888 9a6a40", 2, .8, 1.25, .8, 42, 5.0, 0, None, "Extrait des bancs ocres qui percent les plaines sèches."),
    "schiste": ("6c6a58 8a8870 45443a", 3, 1.2, .75, .9, 38, 4.6, 0, None, "Ramassé en plaques friables le long des torrents."),
    "quartz": ("e4e8ee ffffff a8b4c8", 2, 1.0, 1.0, .5, 70, 3.5, 0, "lumiere", "Cueilli au marteau sur les veines blanches qui traversent le granit."),
    "silex": ("5a5048 8a7c6c d8d0c0", 4, .75, .9, 1.0, 74, 3.2, 0, "feu", "Trouvé en rognons dans la craie et les labours après la pluie."),
    "obsidienne noire": ("17151b 3c3846 9a90b0", 1, .85, .8, .75, 68, 4.0, 1, "ombre", "Ramassée en éclats tranchants au bord des coulées refroidies des Cendres Vives."),
    "pierre-ponce": ("c8c4bc dedad2 8c887e", 2, .7, 1.4, 1.0, 15, 1.2, 0, "vent", "Flotte sur les lacs de cratère et s'échoue sur les berges cendreuses."),
    "tuf": ("b4a684 c8bc9c 7c7054", 3, .95, 1.35, .85, 22, 3.0, 0, "terre", "Découpé à la scie près des sources, là où l'eau dépose la roche."),
    "porphyre": ("7c3c44 9c5a60 e4d0c4", 4, 1.05, 1.2, .65, 82, 6.3, 1, None, "Tiré d'une carrière impériale abandonnée dans les ruines du centre."),
    "gneiss": ("8a847e c4beb6 3e3a38", 1, 1.25, .95, .95, 76, 5.9, 0, "terre", "Fendu dans les parois rubanées du Col Noir."),
    "albâtre": ("f2ead8 fffaf0 d0b890", 3, .85, .9, .2, 20, 3.8, 1, "lumiere", "Détaché à la scie fine dans des grottes sèches, loin de toute pluie."),
    "pierre de lune": ("cdd6e8 eef2ff 8ab4ff", 4, .8, .85, .4, 58, 3.4, 1, "arcane", "Visible seulement les nuits claires, sur les éboulis de la Couronne Blanche."),
    "pierre de lave": ("2c2422 5a3a30 ff6a20", 2, 1.0, 1.3, .9, 60, 4.2, 1, "feu", "Sortie encore tiède des fissures des Cendres Vives, avec de longues pinces."),
    "pierre de sel": ("f0d4cc fbeae4 c89c94", 1, .9, 1.05, .55, 18, 2.6, 0, "eau", "Découpée en blocs dans les bancs roses sous les Champs de Sel."),
    "pierre de brume": ("8c8a9c b4b2c4 c8b8ff", 3, 1.1, 1.1, .7, 45, 3.6, 1, "ombre", "Repêchée au fond des tourbières, froide même en plein été."),
    "pierre runique": ("5c6466 7e888a 4affd0", 4, 1.2, 1.15, .8, 84, 5.5, 2, "arcane", "Arrachée aux stèles brisées de Sablerune, où les signes brillent encore."),
}


def pierres(x):
    s = re.sub(r"^pierre_bloc_de_", "", x["id"])
    k = next(k for k in PIERRES if slug(k) == s)
    c, va, lo, ep, det, dur, poids, rg, el, gis = PIERRES[k]
    forme = {"quartz": "cristal", "silex": "pierre_bloc", "pierre runique": "eclat_rune"}.get(k, "pierre_bloc")
    usages = {"quartz": "enchantement decoration", "silex": "forge commerce", "pierre runique": "enchantement forge",
              "pierre de lune": "enchantement decoration", "pierre de sel": "cuisine decoration"}.get(k, "decoration forge commerce")
    nom = f"Bloc {de(k)}" if k != "pierre-ponce" else "Bloc de pierre ponce"
    return fiche(nom, forme, cols(c), P(va, lo, ep, det, k in ("pierre de lune", "pierre de lave", "pierre runique")),
                 rar(rg), el, (dur, 10, 3, 55 if rg else 18, 0), poids, usages, gis)


# ============================================================ Gemmes
# clé : (nom, genre, couleurs, rang, élément, dureté, gisement, variante, long, épais)
GEMMES = {
    "amethyste": ("améthyste", "f", "8a4cc0 b884e8 4c2472", 0, "arcane", 70, "dans des géodes violettes au creux des falaises", 1, 1.0, 1.0),
    "rubis": ("rubis", "m", "c01034 ff4a66 6a0418", 1, "feu", 90, "dans des poches de marbre tachées de rouge", 2, .95, 1.1),
    "saphir": ("saphir", "m", "1c48b8 5c8cf0 0a1c60", 1, "eau", 90, "dans les graviers lavés des torrents de montagne", 3, 1.05, 1.0),
    "emeraude": ("émeraude", "f", "0c9a54 46d890 045030", 1, "nature", 80, "dans des veines de schiste sous la Sylve Grise", 4, 1.2, .95),
    "topaze": ("topaze", "f", "e8a43c ffd488 9c5a10", 0, "foudre", 80, "dans les cavités des granits pâles", 1, 1.3, .85),
    "opale": ("opale", "f", "dfe8e4 8ae0d0 f0a0c8", 1, "lumiere", 58, "dans des nodules enfouis sous l'argile sèche de Sablerune", 2, .85, 1.25),
    "jade": ("jade", "m", "58a878 90cca4 2c6448", 0, "terre", 65, "en galets lourds dans le lit des rivières", 3, .9, 1.3),
    "grenat": ("grenat", "m", "821c2c b84450 440a14", 0, "sang", 72, "enchâssé dans le gneiss du Col Noir", 4, .8, 1.15),
    "onyx": ("onyx", "m", "1c1a20 4a4652 cfc8d0", 0, "ombre", 68, "en bandes sombres dans d'anciennes bulles de lave", 1, 1.1, 1.2),
    "turquoise": ("turquoise", "f", "34b8b4 7ce0d8 6c4a2c", 0, "eau", 52, "en filets dans la roche aride des oasis", 2, .75, 1.35),
    "lapis_lazuli": ("lapis-lazuli", "m", "20369c 3c5cd0 e0b840", 1, "arcane", 54, "dans les marbres des hautes galeries", 3, 1.0, 1.4),
    "citrine": ("citrine", "f", "f0c830 ffe878 b88a0c", 0, "lumiere", 70, "dans des géodes chauffées par d'anciennes coulées", 4, 1.1, .9),
    "peridot": ("péridot", "m", "a0c828 d0ec60 627c10", 0, "vent", 66, "en grains verts dans les basaltes fendus", 1, .85, .85),
    "diamant": ("diamant", "m", "dcf0ff ffffff 98c4e8", 2, "lumiere", 100, "dans les cheminées de roche bleue, au plus profond des mines", 2, 1.0, 1.05),
    "aigue_marine": ("aigue-marine", "f", "8cd8e4 c8f4fa 408c9c", 0, "eau", 76, "dans les fissures des falaises marines", 3, 1.4, .8),
    "il_de_tigre": ("œil-de-tigre", "m", "9c6418 e0a434 4a2c08", 0, "terre", 68, "en veines soyeuses dans les roches ferrugineuses", 4, .95, 1.25),
    "corail": ("corail", "m", "ec6450 ff9c84 b03428", 0, "eau", 35, "sur les hauts-fonds des Rives, à la drague légère", 1, 1.15, 1.0),
    "ambre": ("ambre", "m", "d8861c ffbc4c 7c4408", 0, "nature", 30, "dans les bancs de vieille résine sous les racines de la Sylve Grise", 2, .9, 1.2),
    "perle": ("perle", "f", "ece4dc fffaf4 c4b0c8", 1, "eau", 32, "au creux de coquillages que l'on remonte à marée basse", 3, 1.0, .95),
    "cristal_de_roche": ("cristal de roche", "m", "d4e4ec f6ffff 90a8b4", 0, None, 70, "en aiguilles limpides au plafond des grottes", 4, 1.45, .75),
    "cristal_de_givre": ("cristal de givre", "m", "8cd0f4 dcf6ff 3c80c0", 2, "givre", 62, "dans les crevasses qui ne dégèlent jamais de la Couronne Blanche", 1, 1.25, .9),
    "cristal_de_braise": ("cristal de braise", "m", "f0601c ffb440 8c1c08", 2, "feu", 72, "près des évents brûlants des Cendres Vives", 2, .9, 1.15),
    "cristal_d_ombre": ("cristal d'ombre", "m", "3c2458 7c4cb0 14081c", 2, "ombre", 68, "dans les cavités noires sous les tourbières", 3, 1.35, 1.0),
    "cristal_de_foudre": ("cristal de foudre", "m", "f4e048 fffcc0 6c5ce0", 2, "foudre", 66, "là où la foudre a fondu le sable des crêtes", 4, 1.5, .7),
}


def gemmes(x):
    i = x["id"]
    if i == "cristal_givre":
        return fiche("Cristal de givre", "cristal", cols("a8dcf8 ecfaff 5898d0"), P(3, .8, 1.25, .35, True), "rare", "givre",
                     (48, 30, 3, 66, 0), 0.8, "enchantement forge",
                     "Brisé sur les souches gelées et les fontes tardives, puis gardé au frais dans une bourse de laine.")
    taille = i.startswith("gemme_taillee_")
    s = re.sub(r"^gemme_taillee_|^gemme_", "", i)
    s = re.sub(r"_(brut|brute|taille|taillee)$", "", s)
    nom, g, c, rg, el, dur, gis, va, lo, ep = GEMMES[s]
    c = cols(c)
    e = "e" if g == "f" else ""
    cristal = s.startswith("cristal")
    if not taille:
        forme = {"corail": "branche", "perle": "coquillage"}.get(s, "cristal" if cristal or s in ("amethyste", "citrine") else "gemme_brute")
        verbe = "Remonté" if s in ("corail", "perle") else "Dégagé au burin"
        if s == "perle":
            verbe = "Trouvé"
        return fiche(f"{cap(nom)} brut{e}", forme, c, P(va, lo, ep, .6, rg >= 2), rar(rg), el,
                     (dur, 20, 2, 60 + rg * 10, 0), 0.6, "enchantement commerce",
                     f"{verbe}{e} {gis}.")
    forme = "perle" if s == "perle" else "gemme_taillee"
    lapidaire = ["à Mareval", "à Brèchemoulin", "à Cruxmont", "à Cantelame", "à Auréval"][h(i, 5)]
    geste = {"perle": "Triée et percée chez un joaillier", "corail": "Poli en cabochon chez un lapidaire",
             "ambre": "Poli à la peau chez un lapidaire", "opale": "Polie en dôme chez un lapidaire"}.get(s, f"Taillé{e} à la meule chez un lapidaire")
    return fiche(f"{cap(nom)} taillé{e}", forme, [clair(c[0], .12), clair(c[1], .2), rgb("e8c060") if rg >= 1 else c[2]],
                 P(va % 4 + 1, lo, ep, .85, rg >= 2), rar(rg + 1), el,
                 (dur, 35, 2, 72 + rg * 9, 0), 0.3, "enchantement decoration commerce",
                 f"{geste} {lapidaire}, à partir d'une pierre brute trouvée {gis}.")


# ============================================================ Herbes, fleurs, champignons
# herbe : (forme, couleurs, variante, rang, élément, usages, habitat)
HERBES = {
    "sauge": ("herbe_bouquet", "8ea88c b8c8b0 7a68b0", 1, 0, "nature", "alchimie cuisine", "en touffes grises sur les talus secs"),
    "menthe": ("feuille", "3ca85c 7cd488 2c6c3c", 2, 0, "eau", "cuisine alchimie", "les pieds au frais près des fossés"),
    "thym": ("herbe_bouquet", "6c8454 a8b48c c890c0", 2, 0, "terre", "cuisine alchimie", "en coussins ras sur les pierres chaudes"),
    "romarin": ("herbe_bouquet", "446858 7ca090 8ca0e0", 3, 0, "vent", "cuisine alchimie", "en buissons raides sur les versants ensoleillés"),
    "camomille": ("fleur", "f8f6ee f4c824 6c9448", 1, 0, "lumiere", "alchimie commerce", "au bord des chemins et des friches"),
    "valériane": ("racine", "a88c64 e8c4d0 5c7c40", 2, 0, "ombre", "alchimie", "dans les prés humides, dont on arrache la souche"),
    "achillée": ("fleur", "e8e4d4 d0ccb4 56803c", 3, 0, "sang", "alchimie", "parmi les herbes hautes des talus"),
    "plantain": ("feuille", "6c9c38 a0c464 8c7c50", 1, 0, "terre", "alchimie cuisine", "dans la terre tassée des sentiers"),
    "ortie": ("feuille", "2c6c28 4c9440 b4d080", 3, 0, "poison", "alchimie couture cuisine", "près des ruines et des vieux enclos"),
    "millepertuis": ("fleur", "f4cc20 e89810 4c7830", 2, 0, "lumiere", "alchimie enchantement", "dans les clairières en plein soleil"),
    "consoude": ("feuille", "54803c 88a860 9060a8", 4, 0, "nature", "alchimie", "en larges feuilles au bord des mares"),
    "bardane": ("feuille_legume", "648c48 90ac68 a04888", 2, 0, "terre", "alchimie cuisine", "dans les décombres et les lisières grasses"),
    "gentiane": ("fleur", "2c48c8 5878e8 4c7440", 4, 0, "eau", "alchimie", "sur les pelouses d'altitude"),
    "arnica": ("fleur", "f8a818 d87008 5c8438", 1, 0, "sang", "alchimie commerce", "sur les prés maigres de montagne"),
    "lavande": ("herbe_bouquet", "8c6cc8 b498e4 7c9470", 4, 0, "vent", "alchimie commerce decoration", "en rangs parfumés sur les coteaux secs"),
    "mélisse": ("feuille", "8cc84c c0e488 4c8430", 3, 0, "nature", "alchimie cuisine", "à l'ombre douce des jardins retournés à la friche"),
    "verveine": ("herbe_bouquet", "7ca464 bcd4a0 d0a0d8", 1, 0, "eau", "alchimie cuisine", "en tiges fines au bord des lavoirs"),
    "reine-des-prés": ("fleur", "f4ecc8 e4d490 6c8c3c", 4, 0, "eau", "alchimie cuisine", "en panaches crème dans les fonds marécageux"),
    "pissenlit": ("fleur", "ffd81c f4b000 64a034", 3, 0, None, "cuisine alchimie", "dans n'importe quelle pâture"),
    "trèfle": ("feuille", "309848 68c46c f0e0e8", 2, 0, "nature", "alchimie commerce", "en tapis dans les prairies broutées"),
    "fougère": ("feuille", "2c7c44 58a864 8c6030", 4, 0, "nature", "alchimie decoration", "en crosses dans les sous-bois ombreux"),
    "ail des ours": ("feuille_legume", "3c9440 70bc58 f4f4e8", 1, 0, "terre", "cuisine alchimie", "en nappes odorantes sous les hêtres"),
    "belladone": ("baie", "241430 4c2c58 4c7c38", 3, 1, "poison", "alchimie", "à l'ombre des murs écroulés, à ne cueillir que ganté"),
    "digitale": ("fleur", "c84c98 e88cc0 54783c", 2, 1, "poison", "alchimie", "en hampes dans les coupes forestières"),
    "aconit": ("fleur", "3c2c8c 6450b4 3c6c34", 3, 1, "poison", "alchimie enchantement", "près des eaux froides de montagne"),
    "mandragore": ("racine", "c09868 7c5c38 5ca040", 4, 1, "ombre", "alchimie enchantement", "dans la terre meuble au pied des gibets, racine entière"),
    "lotus": ("fleur", "f4a8c8 fce4ec 2c8c68", 4, 1, "eau", "alchimie enchantement decoration", "à la surface des bassins dormants"),
    "sang-de-dragon (herbe)": ("herbe_bouquet", "a81c20 e84c30 3c1c14", 4, 2, "sang", "alchimie enchantement", "en touffes rouges sur les roches encore chaudes"),
    "mousse luisante": ("mousse", "5cd88c b4ffd0 244c34", 1, 1, "lumiere", "alchimie enchantement decoration", "sur les pierres suintantes des grottes, où elle éclaire"),
    "lichen des cimes": ("mousse", "c4c890 e4e4bc 8c9c6c", 3, 0, "givre", "alchimie couture", "en plaques sur les rochers balayés par le vent"),
}
HSLUG = {slug(k): k for k in HERBES}


def herbes(x):
    if x["id"] == "herbe_pale":
        return fiche("Herbe pâle", "herbe_bouquet", cols("b4c4a0 dce4cc 8c9478"), P(2, .85, .9, .3), "commun", "nature",
                     (3, 0, 55, 20, 45), 0.2, "alchimie cuisine",
                     "Arrachée à la main dans les touffes décolorées qui bordent les chemins autour de Mareval.")
    s = x["id"][len("herbe_"):]
    k = HSLUG[max((s_ for s_ in HSLUG if s.startswith(s_)), key=len)]
    forme, c, va, rg, el, usages, hab = HERBES[k]
    r = x["region"]
    c = cols(c)
    rg = rg + (1 if x["niveau"] >= 7 and rg < 2 else 0)
    base_nom = "sang-de-dragon" if k.startswith("sang") else k
    nom = cap(base_nom) + " " + REG[r][0] if not k.startswith("sang") else "Herbe sang-de-dragon " + REG[r][0]
    n = list(HERBES).index(k)
    lumineux = k == "mousse luisante"
    return fiche(nom, forme, [teinte(c[0], r, .22), teinte(c[1], r, .16), mix(c[2], rgb(REG[r][2]), .45)],
                 preg(r, va, .9 + (n % 5) * .05, .9 + (n % 3) * .1, .3 + (n * 3 % 7) * .1, lumineux), rar(rg), el,
                 (3, 0, 55, 30 + rg * 15, 50), 0.2, usages, f"Cueilli{'e' if k in HERBE_FEM else ''} {REG[r][7]}, {hab}.")


HERBE_FEM = {"sauge", "menthe", "camomille", "valériane", "achillée", "ortie", "consoude", "bardane", "gentiane",
             "lavande", "mélisse", "verveine", "reine-des-prés", "fougère", "belladone", "digitale", "mandragore",
             "sang-de-dragon (herbe)", "mousse luisante", "arnica"}

# fleur / champignon : (couleurs, variante, long, épais, rang, élément, usages, lieu)
FLEURS = {
    "rose sauvage": ("e85c84 f8a0b4 3c7430", 1, .9, 1.0, 0, "nature", "alchimie decoration", "Coupée sur les églantiers qui grimpent aux haies des rives, gants aux mains."),
    "coquelicot": ("e0241c 1c1414 5c8c38", 2, 1.1, .8, 0, "sang", "alchimie decoration", "Cueilli au milieu des blés et sur les talus fraîchement retournés."),
    "bleuet": ("2c6ce8 1c3c9c 789860", 3, 1.0, .7, 0, "eau", "alchimie decoration commerce", "Ramassé en bordure des champs caillouteux, en petits bouquets."),
    "lys": ("fbf8f0 f0c040 4c8c3c", 4, 1.3, 1.0, 0, "lumiere", "alchimie decoration commerce", "Coupé dans les jardins d'anciens sanctuaires, près des bassins."),
    "orchidée": ("c060d0 f8e0f8 447844", 1, 1.2, .9, 1, "arcane", "alchimie decoration commerce", "Dénichée à la fourche des vieux troncs, dans les bois les plus humides."),
    "iris": ("5c3cc0 f0d040 5c9450", 2, 1.4, .9, 0, "eau", "alchimie decoration", "Coupé, les bottes dans la vase, au bord des étangs."),
    "tournesol": ("ffc408 5c3410 5c8c28", 3, 1.2, 1.4, 0, "lumiere", "cuisine decoration", "Tranché à la serpe dans les champs qui suivent le soleil."),
    "pensée": ("7c2c9c ffd84c 3c6c34", 4, .7, 1.2, 0, None, "decoration commerce", "Cueillie au ras des murets, dans les jardins et les friches."),
    "primevère": ("fce86c f4b41c 70ac44", 1, .65, 1.1, 0, "nature", "alchimie cuisine", "Ramassée au premier redoux, sur les talus exposés au sud."),
    "violette": ("5c34a0 9c74d8 2c5c2c", 2, .6, .9, 0, "ombre", "alchimie cuisine commerce", "Cueillie à l'ombre fraîche des haies, au ras des feuilles."),
    "jonquille": ("ffe020 ff9c10 4c8c48", 3, 1.15, 1.05, 0, "vent", "decoration alchimie", "Coupée dans les prés mouillés en sortie d'hiver."),
    "pivoine": ("d83470 f890b4 2c5c34", 4, .85, 1.5, 0, "sang", "alchimie decoration commerce", "Coupée dans les vergers abandonnés, où elle refleurit seule."),
    "chardon": ("a04cb0 6c8c74 c8d0c0", 1, 1.05, 1.15, 0, "vent", "alchimie cuisine", "Sectionné avec des gants épais sur les pâtures délaissées."),
    "edelweiss": ("f0f0e4 d8cc7c 98a488", 2, .75, 1.0, 1, "givre", "alchimie decoration commerce", "Trouvé sur les vires rocheuses, au-dessus des dernières herbes."),
    "fleur de sel": ("f4eee8 f0b0c0 a8a488", 3, .8, .85, 0, "eau", "cuisine alchimie", "Cueillie sur les digues blanchies des salines, où seule elle pousse."),
    "fleur de givre": ("b4e4fc ffffff 6ca0c8", 4, 1.0, .75, 1, "givre", "alchimie enchantement", "Détachée des congères à l'aube, avant que le soleil ne la casse."),
    "fleur de cendre": ("8c847c ff7c34 3c3430", 1, .95, .95, 1, "feu", "alchimie enchantement", "Cueillie sur les coulées refroidies, parmi les premières pousses."),
    "fleur de brume": ("c0b4d8 e8e0f8 586070", 2, 1.35, .7, 1, "ombre", "alchimie enchantement", "Coupée dans les tourbières, visible seulement quand le brouillard se pose."),
    "fleur lunaire": ("d8e4ff 8c9cff 2c3c5c", 3, 1.25, 1.1, 2, "arcane", "alchimie enchantement", "Ne s'ouvre qu'à la pleine lune, dans les cours des ruines du centre."),
    "fleur des sables": ("f0b464 d8543c 8c9450", 4, .7, 1.3, 0, "terre", "alchimie commerce", "Ramassée au creux des dunes, quelques jours après une rare averse."),
}
CHAMPIS = {
    "cèpe": ("8c5428 ecdcb8 c89c60", 1, .9, 1.4, 0, "terre", "cuisine commerce", "Ramassé au pied des chênes et des épicéas après les pluies douces."),
    "girolle": ("f0a81c f8c850 b87408", 2, .9, .9, 0, "nature", "cuisine commerce", "Trouvée dans la mousse, en petites troupes sous les hêtres."),
    "morille": ("7c5c34 d8c49c 3c2c18", 3, 1.2, 1.0, 1, "terre", "cuisine commerce", "Cherchée au printemps sur les sols brûlés et les vergers délaissés."),
    "truffe": ("241c18 4c4038 a89478", 4, .65, 1.4, 1, "terre", "cuisine commerce", "Déterrée sous les chênes avec l'aide d'un porc ou d'un chien dressé."),
    "chanterelle": ("e8c844 9c8c4c f8e088", 1, 1.25, .75, 0, "nature", "cuisine", "Cueillie en touffes dans les litières humides de l'automne."),
    "amanite tue-mouches": ("d81c14 fdf8ec e8d8b8", 2, 1.15, 1.2, 0, "poison", "alchimie", "Coupée avec précaution à la lisière des boulaies, jamais pour la table."),
    "pied-de-mouton": ("e8c090 f4e0c0 b48858", 3, .75, 1.25, 0, None, "cuisine", "Ramassé en cercles dans les sous-bois clairs, jusqu'aux premières gelées."),
    "trompette de la mort": ("2c2830 54505c 8c8494", 4, 1.3, .7, 0, "ombre", "cuisine commerce", "Repérée dans les feuilles noires des fonds de ravin."),
    "champignon luisant": ("4ce0c0 b8fff0 1c5448", 1, 1.0, .9, 1, "lumiere", "alchimie enchantement", "Détaché des troncs pourris, repérable à sa lueur la nuit."),
    "champignon des cavernes": ("b4a8a0 e8e0d8 6c605c", 2, 1.4, .8, 0, "terre", "cuisine alchimie", "Cueilli dans les galeries abandonnées, sur les étais moisis."),
    "bolet pourpre": ("7c1c54 c8a0a0 e83c6c", 3, .95, 1.5, 1, "sang", "alchimie", "Trouvé sur les terres volcaniques, la chair bleuit à la coupe."),
    "oreille de brume": ("6c6480 a498b8 3c344c", 4, .8, .8, 0, "ombre", "cuisine alchimie", "Décollée des souches noyées des tourbières."),
    "champignon de cendre": ("5c5450 ff8c3c 98908c", 1, .8, 1.1, 1, "feu", "alchimie", "Pousse dans la cendre encore tiède, on le prend à la spatule."),
    "mycélium ancien": ("d8cca4 8cf08c 5c4c34", 2, 1.5, 1.1, 3, "nature", "alchimie enchantement", "Prélevé en plaque vivante sous les dalles des ruines du centre."),
    "lycoperdon": ("ece4cc c8b890 8c7c58", 3, .7, 1.05, 0, "vent", "alchimie cuisine", "Ramassé jeune et blanc dans les prés ras."),
    "coulemelle": ("c8a47c f0e4cc 6c4c30", 4, 1.55, 1.1, 0, None, "cuisine commerce", "Coupée dans les pâtures, grande ombrelle visible de loin."),
    "pleurote": ("8c94a0 e4e4e0 505c6c", 1, 1.05, 1.3, 0, None, "cuisine", "Détachée en étages sur les troncs de peupliers abattus."),
    "vesse-de-loup": ("c4bca0 8c7454 f0e8d0", 2, .65, .75, 0, "poison", "alchimie", "Ramassée mûre dans les landes, en évitant de la crever."),
    "russule": ("b82c64 fcf4e8 e070a0", 3, 1.05, 1.0, 0, None, "cuisine", "Cueillie dans presque tous les bois d'été, lames cassantes."),
    "champignon cristallin": ("a8d8f0 f0fcff 7c6cd0", 4, 1.2, .95, 1, "arcane", "alchimie enchantement commerce", "Brisé sur les parois des géodes, où il pousse comme un minéral."),
}


def fleur_champi(x):
    T = FLEURS if x["famille"] == "fleur" else CHAMPIS
    pre = "fleur_" if x["famille"] == "fleur" else "champi_"
    k = next(k for k in T if pre + slug(k) == x["id"])
    c, va, lo, ep, rg, el, usages, ph = T[k]
    forme = "fleur" if T is FLEURS else "champignon"
    lueur = k in ("fleur lunaire", "champignon luisant", "mycélium ancien", "fleur de givre")
    base = (2, 0, 50, 35 + rg * 18, 30) if T is FLEURS else (8, 0, 45, 25 + rg * 18, 45)
    return fiche(cap(k), forme, cols(c), P(va, lo, ep, .25 + h(x["id"], 7) * .1, lueur), rar(rg), el, base,
                 0.15 if T is FLEURS else 0.25, usages, ph)


# ============================================================ Céréales et farines
# (grain, farine, forme, variante, long, épais, rang, champ)
CEREALES = {
    "blé": ("e0b450 f4d884 a07c28", "f4ecd8 fffaee c4a878", "gerbe", 1, 1.0, 1.0, 0, "Moissonné à la faux dans les champs blonds autour de Brèchemoulin."),
    "orge": ("d4bc6c ecd8a0 8c7438", "e8dcbc f8f0d8 a89058", "epis", 2, 1.15, .9, 0, "Récoltée tôt sur les terres légères, avec ses longues barbes."),
    "avoine": ("d8cc94 ece4b8 9c9460", "e4d8c0 f4ecdc 9c8864", "gerbe", 3, 1.2, .8, 0, "Fauchée dans les champs humides et frais des fermes du littoral."),
    "seigle": ("a89060 c8b488 6c5834", "c4b498 dcd0b8 7c6848", "epis", 4, 1.35, .75, 0, "Coupé sur les terres pauvres où le blé ne vient pas."),
    "maïs": ("f8c824 ffe468 6c9c34", "f8dc78 fceeb0 c8982c", "epis", 1, .9, 1.45, 0, "Cueilli à la main, épi par épi, dans les parcelles bien arrosées."),
    "riz": ("ece4c0 faf6dc 88a44c", "faf8f2 ffffff d4ccb8", "gerbe", 2, .95, .95, 0, "Coupé les pieds dans l'eau, dans les casiers inondés des basses terres."),
    "millet": ("e8c448 f8dc7c b48418", "ecd488 f8e8b4 b49440", "epis", 3, .7, 1.2, 0, "Récolté dans les jardins secs, en grappes serrées de petits grains."),
    "sarrasin": ("5c4438 8c6c58 e8dce0", "bcae9c d4c8b8 6c5848", "graine", 4, 1.0, 1.0, 0, "Battu sur l'aire après la fauche des champs à fleurs blanches."),
    "épeautre": ("c88c48 e0ac6c 8c5820", "ecdcc0 f8ecd8 b48c5c", "gerbe", 4, 1.1, 1.2, 1, "Moissonné dans de rares parcelles d'altitude gardées par les vieilles familles."),
    "sorgho": ("a44c28 cc7444 6c8c34", "d8b49c ecd0bc 984c34", "epis", 2, 1.3, 1.1, 0, "Récolté en lourdes têtes rousses au sud des Champs de Sel."),
}


def cereales(x):
    i = x["id"]
    if i == "farine_cendre":
        return fiche("Farine de cendre", "sac_farine", cols("b8b0a4 d8d0c4 6c645c"), P(3, .85, .9, .25), "commun", "feu",
                     (2, 0, 20, 12, 40), 1.0, "cuisine",
                     "Moulue à la meule à bras à partir de grain grillé sous la cendre, chez les meuniers de Mareval.")
    farine = i.startswith("farine_")
    s = i.split("_")[-1]
    k = next(k for k in CEREALES if slug(k) == s)
    g, f, forme, va, lo, ep, rg, ph = CEREALES[k]
    el = "nature" if k in ("blé", "riz") else "terre"
    if farine:
        return fiche(f"Farine {de(k)}", "sac_farine", [rgb("c8ac7c") if va % 2 else rgb("b4946c"), cols(f)[0], cols(f)[2]],
                     P(va, .8 + (va * .1) + rg * .1, ep * .95, .3 + h(i, 5) * .1), rar(rg), el, (2, 0, 20, 10, 45), 1.0, "cuisine commerce",
                     f"Moulue au moulin de Brèchemoulin à partir de grain {de(k)} bien sec, puis ensachée.")
    return fiche(cap(k), forme, cols(g), P(va, lo, ep, .5), rar(rg), el, (5, 0, 40, 12, 40), 0.6, "cuisine commerce", ph)


# ============================================================ Fibres, fils, tissus
# clé : (nom, genre, couleurs, forme brute, variante, long, épais, rang, élément, dureté, source de la fibre)
FIBRES = {
    "coton": ("coton", "m", "f4f2ea ffffff 8c7450", "fibre_ballot", 1, 1.0, 1.0, 0, None, 5, "Récolté à la main sur les cotonniers des champs chauds, capsule après capsule."),
    "lin": ("lin", "m", "cfbc8c e4d4a8 7ca0c8", "fibre_ballot", 2, 1.3, .85, 0, "nature", 10, "Arraché après la floraison bleue, puis roui dans les mares près des fermes."),
    "chanvre": ("chanvre", "m", "a8a46c c4c088 5c7c34", "fibre_ballot", 3, 1.15, 1.25, 0, "terre", 18, "Coupé dans les chènevières, roui puis teillé à la ferme."),
    "laine_de_mouton": ("laine de mouton", "f", "ece4d0 faf4e4 a8987c", "laine", 1, 1.0, 1.15, 0, None, 4, "Tondue au printemps sur les mouflons et moutons sauvages capturés."),
    "laine_de_chevre": ("laine de chèvre", "f", "bcb0a0 d4ccbc 6c5c4c", "laine", 2, 1.25, .9, 0, "vent", 6, "Peignée sur les chèvres des rochers, ou ramassée aux ronces après la mue."),
    "soie_sauvage": ("soie sauvage", "f", "dcc07c f0dca4 9c7c34", "cocon", 3, 1.0, 1.0, 1, "nature", 14, "Décrochée des cocons abandonnés dans les chênaies, puis dévidée à l'eau chaude."),
    "soie_d_araignee": ("soie d'araignée", "f", "d8dce8 f8faff 8c90b0", "soie_bobine", 4, 1.1, .9, 1, "poison", 30, "Enroulée sur un bâton à partir des grandes toiles de la Sylve Grise."),
    "jute": ("jute", "m", "b08c54 c8a870 74582c", "fibre_ballot", 4, .85, 1.4, 0, "terre", 16, "Fauché dans les terres inondées, puis battu pour détacher les filaments."),
    "ramie": ("ramie", "f", "bcd0a0 d8e4c0 5c8c4c", "fibre_ballot", 1, 1.45, .7, 0, "eau", 20, "Écorcée tige à tige dans les jardins humides, à la lame de bois."),
    "laine_d_yack": ("laine de yack", "f", "5c4434 846450 c4a484", "laine", 3, .8, 1.4, 1, "givre", 8, "Peignée sous le ventre des grands bovins des plateaux de la Couronne Blanche."),
    "fibre_de_brume": ("fibre de brume", "f", "9c94bc ccc4e8 584c80", "fibre_ballot", 2, 1.2, 1.05, 2, "ombre", 24, "Recueillie au peigne sur les joncs de Brume-Noire, avant le lever du soleil."),
    "fibre_d_astral": ("fibre astrale", "f", "5c6cd8 b8c8ff ffe8a0", "fibre_ballot", 3, 1.35, 1.2, 3, "arcane", 45, "Ramassée en filaments luisants dans les cratères de l'Antique Couronne après une pluie d'étoiles."),
}


def fibres(x):
    i = x["id"]
    if i == "fil_lin":
        return fiche("Fil de lin", "bobine_fil", cols("b4a488 ccbca0 7c5c3c"), P(1, .85, .85, .25), "commun", None,
                     (8, 0, 72, 15, 0), 0.3, "couture commerce",
                     "Filé au fuseau par les femmes de pêcheurs de Mareval, avec du lin encore un peu rêche.")
    if i == "tissu_lin":
        return fiche("Tissu de lin", "rouleau_tissu", cols("bcae94 d4c8ae 8c6c4c"), P(1, .9, .85, .25), "commun", None,
                     (12, 0, 75, 15, 0), 0.8, "couture commerce decoration",
                     "Tissé à l'atelier à partir de fil de lin écru, puis roulé sur une latte.")
    fil, tis = i.startswith("fil_"), i.startswith("tissu_")
    s = re.sub(r"^(fibre|fil_fil|tissu_tissu)_", "", i)
    s = re.sub(r"^(de|d)_", "", s) if (fil or tis) else re.sub(r"_(brut|brute)$", "", s)
    nom, g, c, forme, va, lo, ep, rg, el, dur, src = FIBRES[s]
    c = cols(c)
    lueur = rg >= 2
    if not (fil or tis):
        e = "e" if g == "f" else ""
        return fiche(f"{cap(nom)} brut{e}", forme, c, P(va, lo, ep, .7, lueur), rar(rg), el, (dur, 0, 70, 20 + rg * 22, 0),
                     0.6, "couture commerce", src)
    nom2 = {"lin": "lin fin"}.get(s, nom)
    if s == "fibre_d_astral":
        nom2 = "fibre astrale"
    if fil:
        return fiche(f"Fil {de(nom2)}", "bobine_fil", [c[0], c[1], rgb("8c6438") if rg < 2 else c[2]],
                     P(va % 4 + 1, lo, ep * .95, .35 + rg * .15, lueur), rar(rg), el, (dur + 3, 0, 72, 24 + rg * 22, 0),
                     0.3, "couture enchantement" if rg >= 1 else "couture commerce",
                     f"Filé au rouet dans un atelier de tisserand, à partir {de(nom)} {'triée' if g == 'f' else 'trié'} puis {'préparée' if g == 'f' else 'préparé'}.")
    return fiche(f"Tissu {de(nom2)}", "rouleau_tissu", [clair(c[0], -.06), c[1], c[2]],
                 P((va + 1) % 4 + 1, lo, ep, .5 + rg * .12, lueur), rar(rg), el, (dur + 10, 0, 70, 24 + rg * 22, 0),
                 0.9, "couture decoration commerce", f"Tissé au métier à partir de fil {de(nom2)}, puis foulé et roulé à l'atelier.")


# ============================================================ Légumes
# (forme, couleurs, variante, long, épais, rang, élément, poids, lieu)
LEGUMES = {
    "carotte": ("racine_legume", "f07c14 f89c3c 3c9430", 1, 1.4, .75, 0, "terre", .3, "Tirée par les fanes dans les potagers à terre sableuse."),
    "navet": ("racine_legume", "eee8ec a0408c 5c9c3c", 2, .8, 1.3, 0, "terre", .4, "Arraché à l'automne dans les carrés des fermes de Brèchemoulin."),
    "poireau": ("feuille_legume", "f0f0dc 6cac54 2c6c44", 3, 1.55, .65, 0, "eau", .5, "Déterré à la bêche dans les planches buttées, même sous le givre."),
    "oignon": ("racine_legume", "c8802c e8ac54 8c9c50", 3, .65, 1.4, 0, "terre", .3, "Soulevé puis mis à sécher en bottes au soleil des cours de ferme."),
    "ail": ("racine_legume", "f0e8e0 c8a0c0 a89870", 4, .7, 1.0, 0, "terre", .15, "Récolté en têtes dans les jardins secs, puis tressé sous les auvents."),
    "chou": ("feuille_legume", "8cc078 c0e0a4 4c845c", 1, .7, 1.45, 0, "nature", 1.4, "Coupé au couteau dans les potagers bien fumés."),
    "betterave": ("racine_legume", "8c1448 b43468 3c7c34", 2, .9, 1.25, 0, "sang", .6, "Arrachée des champs lourds en fin de saison."),
    "radis": ("racine_legume", "e0284c f8f0f0 54a434", 1, .75, .8, 0, "feu", .1, "Cueilli quelques semaines après le semis, au bord des planches."),
    "courge": ("courge", "d8b060 ecd090 4c7c2c", 1, 1.45, .85, 0, "nature", 2.5, "Coupée sur les tas de fumier où elle court, en fin d'été."),
    "potiron": ("courge", "e8641c f8983c 5c6c28", 2, .7, 1.45, 0, "terre", 4.0, "Roulé hors des champs à l'automne, quand la queue se dessèche."),
    "pomme de terre": ("racine_legume", "b48850 d8b47c 6c4c2c", 4, .8, 1.5, 0, "terre", .4, "Déterrée à la fourche dans les buttes des fermes de montagne."),
    "panais": ("racine_legume", "e8dcb4 f8eccc 5c8c3c", 1, 1.55, .95, 0, "terre", .4, "Arraché après les gelées, qui le rendent plus doux."),
    "céleri": ("racine_legume", "c8bc8c ece4c0 408c34", 3, 1.0, 1.45, 0, "eau", .9, "Sorti d'une terre fraîche et riche, débarrassé de ses radicelles."),
    "haricot": ("gousse", "4c9c34 80c454 c8b488", 1, 1.35, .7, 0, "nature", .2, "Cueilli à la main sur les rames, gousse après gousse."),
    "pois": ("gousse", "7cc444 b4e47c 487c28", 2, .9, 1.2, 0, "nature", .2, "Ramassé au petit matin sur les rangs grimpants."),
    "lentille": ("graine", "a47c44 c49c64 6c8c3c", 1, .65, .8, 0, "terre", .5, "Battue sur une toile après séchage des pieds, sur les terres maigres."),
    "fève": ("gousse", "8ca45c c4cc94 4c3c28", 3, 1.05, 1.45, 0, "terre", .3, "Récoltée en grosses cosses veloutées au début de l'été."),
    "aubergine": ("fruit_long", "3c1450 6c3c84 547c34", 1, .95, 1.45, 0, "ombre", .5, "Coupée au sécateur dans les jardins les mieux abrités."),
    "poivron": ("fruit_rond", "d8281c f4a414 3c8430", 4, 1.2, 1.1, 0, "feu", .3, "Détaché des pieds exposés plein sud, contre les murs."),
    "tomate": ("tomate", "e4341c f8642c 3c7c28", 1, 1.0, 1.0, 0, "feu", .3, "Cueillie mûre sur les tuteurs des potagers d'été."),
    "concombre": ("fruit_long", "3c7c34 a4cc6c e8e07c", 2, 1.45, .8, 0, "eau", .5, "Ramassé sous les grandes feuilles des carrés arrosés."),
    "épinard": ("feuille_legume", "28682c 4c9440 8cc468", 2, .85, .8, 0, "nature", .2, "Coupé feuille à feuille dans les planches fraîches."),
    "laitue": ("feuille_legume", "a4d85c d4f090 ecf4cc", 4, .75, 1.2, 0, "eau", .3, "Tranchée au collet dans les jardins, avant qu'elle ne monte."),
    "artichaut": ("feuille_legume", "6c8c5c 94b07c 7c4c80", 3, 1.0, 1.35, 1, "nature", .4, "Coupé sur les vieux pieds des jardins de maître, avant la fleur."),
    "asperge": ("gerbe", "7ca444 a8c46c 6c3c6c", 1, 1.55, .7, 1, "nature", .3, "Cueillie en turions au printemps, sur des buttes entretenues trois ans."),
    "fenouil": ("feuille_legume", "d4e8c4 ecf8dc 68a454", 1, 1.25, 1.1, 0, "vent", .4, "Coupé dans les jardins du littoral, à l'odeur d'anis."),
    "topinambour": ("racine_legume", "c09484 d8b4a4 8c9c3c", 4, 1.15, 1.1, 0, "terre", .4, "Fouillé à la houe au pied de grandes tiges à fleurs jaunes."),
    "patate douce": ("racine_legume", "b45440 ec9448 4c8c44", 2, 1.3, 1.3, 0, "terre", .5, "Déterrée des buttes chaudes au sud des terres cultivées."),
    "salsifis": ("racine_legume", "3c3028 ece0c4 688c34", 1, 1.6, .6, 0, "terre", .3, "Tiré avec patience d'une terre profonde, sans le casser."),
    "rutabaga": ("racine_legume", "d8a850 8c4c74 5c8c48", 2, 1.05, 1.5, 0, "terre", .9, "Arraché des champs froids où les autres racines gèlent."),
}


def legumes(x):
    k = next(k for k in LEGUMES if "legume_" + slug(k) == x["id"])
    forme, c, va, lo, ep, rg, el, poids, ph = LEGUMES[k]
    usages = "cuisine alchimie commerce" if k in ("ail", "betterave", "radis", "céleri") else "cuisine commerce"
    return fiche(cap(k), forme, cols(c), P(va, lo, ep, .2 + h(x["id"], 7) * .1), rar(rg), el, (6, 0, 35, 8, 55), poids, usages, ph)


# ============================================================ Fruits
# (forme, couleurs, variante, long, épais, rang, élément, poids, arbre)
FRUITS = {
    "pomme": ("fruit_rond", "c8282c f0c848 4c8c2c", 1, 1.0, 1.0, 0, "nature", .2, "sur des pommiers à demi sauvages"),
    "poire": ("fruit_rond", "c4c438 e4d868 6c4c20", 2, 1.5, .85, 0, "nature", .2, "sur de hauts poiriers de plein vent"),
    "prune": ("fruit_rond", "5c2878 8c50a4 68903c", 3, 1.2, .8, 0, "ombre", .1, "sur des pruniers qui ploient à la fin de l'été"),
    "cerise": ("baie", "b80c28 ec3c4c 4c742c", 1, .9, 1.3, 0, "sang", .1, "dans la couronne des merisiers, avant les oiseaux"),
    "pêche": ("fruit_rond", "f89468 fcc488 d8485c", 4, .95, 1.15, 0, "lumiere", .2, "sur des pêchers palissés contre de vieux murs"),
    "abricot": ("fruit_rond", "f8a01c fcc050 d8641c", 1, .9, .85, 0, "lumiere", .1, "sur des abricotiers abrités du vent"),
    "raisin": ("grappe", "6c2c74 9c5ca0 5c8c30", 1, 1.0, 1.1, 0, "nature", .4, "sur les treilles retournées à l'état sauvage"),
    "figue": ("fruit_rond", "643458 c8566c 789850", 2, 1.25, 1.2, 0, "terre", .1, "sur des figuiers accrochés aux ruines"),
    "datte": ("fruit_long", "8c4818 b86c2c d8ac5c", 3, .75, .8, 1, "feu", .3, "en régimes au sommet des palmiers"),
    "orange": ("agrume", "f88408 fcac38 3c7c2c", 1, 1.0, 1.15, 0, "lumiere", .2, "sur des orangers gardés à l'abri du gel"),
    "citron": ("agrume", "f8e018 fcf070 5c9434", 2, 1.35, .9, 0, "eau", .2, "sur des citronniers épineux bien exposés"),
    "grenade": ("fruit_rond", "a81830 d8485c f0c090", 3, 1.05, 1.4, 1, "sang", .4, "sur des arbustes secs à fleurs écarlates"),
    "mûre": ("baie", "24102c 4c2c54 5c8c3c", 2, 1.3, 1.0, 0, "ombre", .1, "dans les ronciers au bord des chemins"),
    "framboise": ("baie", "d82460 f8648c 4c8c34", 3, 1.15, .9, 0, "nature", .1, "sur les cannes épineuses des coupes forestières"),
    "myrtille": ("baie", "283c7c 5c74b0 7ca054", 4, .75, 1.15, 0, "eau", .1, "en sous-arbrisseaux ras dans les landes"),
    "fraise": ("baie", "ec2424 fc7848 3ca034", 1, 1.4, 1.3, 0, "nature", .1, "au ras du sol, en lisière des clairières"),
    "groseille": ("grappe", "e81c20 fc6c5c 68a43c", 2, 1.3, .7, 0, "feu", .15, "en petites grappes translucides sous les haies"),
    "cassis": ("grappe", "1c1428 3c2c50 4c7c34", 3, .9, .8, 0, "ombre", .15, "sur des buissons à l'odeur forte, près des mares"),
    "noix": ("noix", "9c7040 c4985c 5c7c34", 1, 1.0, 1.25, 0, "terre", .1, "sous les grands noyers, gaulée à l'automne"),
    "noisette": ("noix", "ac6824 d49448 8cac50", 2, .9, .85, 0, "terre", .05, "dans les coudriers des haies vives"),
    "châtaigne": ("noix", "5c2c18 8c4c2c c8a86c", 3, .85, 1.4, 0, "terre", .1, "dans les bogues tombées sous les châtaigniers"),
    "amande": ("noix", "c4a070 e4c89c 98ac84", 4, 1.45, .7, 0, "vent", .05, "sur des amandiers précoces des coteaux"),
    "baie de genièvre": ("baie", "34486c 7c90ac 3c6450", 2, .65, .65, 0, "vent", .05, "sur les genévriers piquants des pentes"),
    "baie de sureau": ("grappe", "180c20 4c2040 a83c58", 4, 1.15, 1.35, 0, "poison", .15, "en ombelles lourdes au bord des granges"),
    "églantine": ("baie", "e4501c f88c3c 3c5c24", 3, 1.55, .75, 0, "nature", .05, "sur les rosiers sauvages, après la première gelée"),
    "mirabelle": ("fruit_rond", "f8cc20 fce468 e87830", 2, .8, .7, 0, "lumiere", .1, "en secouant les branches au-dessus d'un drap"),
    "coing": ("fruit_rond", "e4c830 f0e070 a89850", 4, 1.35, 1.35, 0, "terre", .3, "sur des cognassiers noueux, couvert de duvet"),
    "melon": ("courge", "c8cc88 f4a44c 5c7c3c", 3, 1.0, .9, 0, "eau", 1.5, "couché sous les feuilles des melonnières"),
    "pastèque": ("courge", "286834 8cc46c e83c4c", 4, 1.2, 1.25, 0, "eau", 4.0, "dans les champs chauds et sableux"),
    "kaki": ("fruit_rond", "f05c0c f88428 8c8448", 3, .8, 1.5, 1, "lumiere", .2, "sur des branches nues, au cœur de l'automne"),
}


def fruits(x):
    s = x["id"][len("fruit_"):]
    k = max((k for k in FRUITS if s.startswith(slug(k) + "_")), key=len)
    forme, c, va, lo, ep, rg, el, poids, arbre = FRUITS[k]
    r = x["region"]
    c = cols(c)
    champ = x["source"] == "champ"
    ph = (f"Récolté dans les vergers cultivés {REG[r][7]}, {arbre}." if champ else
          f"Cueilli à la belle saison {REG[r][7]}, {arbre}.")
    if k not in ("abricot", "raisin", "citron", "cassis", "coing", "melon", "kaki"):
        ph = ph.replace("Récolté ", "Récoltée ", 1).replace("Cueilli ", "Cueillie ", 1)
    rg = rg + (1 if x["niveau"] >= 8 else 0)
    return fiche(f"{cap(k)} {REG[r][0]}", forme, [teinte(c[0], r, .20), teinte(c[1], r, .14), mix(c[2], rgb(REG[r][2]), .40)],
                 preg(r, va, lo, ep, .25 + h(k, 6) * .1), rar(rg), el, (5, 0, 35, 12, 55), poids,
                 "cuisine alchimie commerce" if forme == "baie" else "cuisine commerce", ph)


# ============================================================ Condiments
# (nom, forme, couleurs, variante, long, épais, rang, élément, poids, usages, provenance)
CONDIMENTS = {
    "sel_gris": ("Sel gris", "sel_tas", "a8a8a4 d0d0ca 6c6c68", 1, 1.0, 1.1, 0, "eau", .5, "cuisine commerce", "Raclé au rateau au fond des bassins des Champs de Sel, avec un peu d'argile."),
    "poivre_noir": ("Poivre noir", "epice_bol", "2c2420 5c4c3c 8c5c34", 1, 1.0, 1.0, 0, "feu", .2, "cuisine commerce", "Acheté au sac sur les étals des marchands venus par le port de Mareval."),
    "cannelle": ("Cannelle", "ecorce", "8c4a20 b46c34 5c2c10", 2, 1.4, .7, 0, "feu", .1, "cuisine alchimie commerce", "Écorce levée sur des arbustes cultivés à l'abri, puis roulée et séchée."),
    "clou_de_girofle": ("Clou de girofle", "epice_bol", "5c2c1c 8c4c30 3c1c10", 2, .9, .9, 0, "feu", .1, "cuisine alchimie commerce", "Vendu à la mesure par les épiciers, dans de petits pots scellés."),
    "safran": ("Safran", "epice_bol", "d8300c f87818 ffc020", 3, 1.2, .7, 2, "lumiere", .05, "cuisine alchimie commerce", "Trois filaments par fleur, triés à la pince dans de rares champs gardés."),
    "muscade": ("Muscade", "noix", "a47850 c89c74 c83c28", 1, .7, 1.05, 0, "terre", .1, "cuisine commerce", "Négociée à la pièce par les marchands au long cours d'Auréval."),
    "gingembre": ("Gingembre", "racine", "d4b47c ecd4a4 c8b838", 1, 1.0, 1.35, 0, "feu", .2, "cuisine alchimie", "Arraché en mains noueuses dans les jardins tièdes et humides."),
    "piment": ("Piment", "fruit_long", "d81408 f8481c 3c7c24", 3, 1.35, .6, 0, "feu", .1, "cuisine alchimie commerce", "Acheté en guirlandes séchées sur les marchés de Cantelame."),
    "paprika": ("Paprika", "epice_bol", "b8240c e0501c f88c4c", 1, 1.0, 1.25, 0, "feu", .2, "cuisine commerce", "Piments séchés et pilés par les fermiers, mis en sachets après la récolte."),
    "curcuma": ("Curcuma", "racine", "c87810 f8a810 8c5008", 3, .85, 1.0, 0, "lumiere", .2, "cuisine alchimie couture", "Vendu en poignées de rhizomes par les épiciers, qui en ont les doigts jaunes."),
    "vanille": ("Vanille", "gousse", "2c1810 543020 a47850", 4, 1.6, .6, 1, "nature", .05, "cuisine commerce", "Gousses mûries des mois dans des linges, cultivées dans les serres chaudes."),
    "cardamome": ("Cardamome", "gousse", "9cac6c c4cc94 3c3424", 2, .65, 1.1, 1, "vent", .05, "cuisine alchimie commerce", "Achetée en petites capsules vertes aux caravanes de Sablerune."),
    "anis_etoile": ("Anis étoilé", "graine", "7c3c1c a86034 e0b070", 3, 1.1, .9, 0, "arcane", .05, "cuisine alchimie", "Ramassé sec sous des arbres du sud cultivés en enclos."),
    "coriandre": ("Coriandre", "graine", "c4ac6c dcc890 8c7438", 4, .9, 1.0, 0, "nature", .1, "cuisine commerce", "Graines vendues au boisseau sur les étals de Brèchemoulin."),
    "cumin": ("Cumin", "graine", "8c6c34 ac8c50 5c441c", 2, 1.45, .65, 0, "terre", .1, "cuisine commerce", "Battu sur des draps à partir d'ombelles séchées dans les champs secs."),
    "moutarde": ("Moutarde", "bocal", "d8ac14 f4d034 7c5024", 1, .9, 1.1, 0, "feu", .6, "cuisine commerce", "Achetée en pot de grès chez le marchand, broyée au vinaigre."),
    "sel_rose": ("Sel rose", "sel_tas", "ec9c90 f8c8bc b86c64", 2, .9, .9, 0, "terre", .5, "cuisine alchimie", "Cassé dans les bancs colorés sous les salines, puis égrugé."),
    "sel_de_roche": ("Sel de roche", "sel_tas", "e8ecf0 ffffff a4b8c8", 3, 1.25, 1.3, 0, "terre", .6, "cuisine commerce", "Vendu en gros cristaux, tiré des galeries de Cruxmont."),
    "sucre_brun": ("Sucre brun", "poudre_tas", "8c5420 b47838 5c3410", 2, .95, 1.2, 0, None, .5, "cuisine commerce", "Sirop de canne cuit jusqu'à prendre, vendu émietté par les marchands."),
    "sucre_de_canne": ("Sucre de canne", "sel_tas", "ecd8a0 f8ecc8 b49450", 4, 1.0, .95, 0, None, .5, "cuisine commerce", "Pressé des cannes dans les fermes du sud, puis cristallisé en terrines."),
    "miel_sauvage": ("Miel sauvage", "nectar", "e8940c fcbc28 7c4804", 1, 1.0, 1.1, 0, "nature", .5, "cuisine alchimie commerce", "Prélevé en rayons dans les troncs creux, après avoir enfumé l'essaim."),
    "miel_de_montagne": ("Miel de montagne", "nectar", "a45808 d88420 ecd8a0", 3, 1.15, .9, 1, "nature", .5, "cuisine alchimie commerce", "Récolté sur des ruches accrochées aux parois, et vendu cher à Cruxmont."),
    "sirop_d_erable": ("Sirop d'érable", "fiole", "a84c0c d87c1c e8d4b0", 2, 1.1, 1.1, 0, "nature", .5, "cuisine commerce", "Sève recueillie au dégel puis réduite de longues heures dans les fermes."),
    "vinaigre": ("Vinaigre", "fiole", "a4383c d46c64 c8b488", 4, 1.35, .8, 0, "poison", .6, "cuisine alchimie", "Vin tourné sur sa mère dans le tonneau d'un marchand, puis mis en flacon."),
    "huile_d_olive": ("Huile d'olive", "huile_jarre", "a8a81c d4cc40 b0704c", 1, 1.2, 1.0, 0, None, 1.0, "cuisine alchimie commerce", "Pressée des olives au moulin de la ferme et gardée en jarre de terre."),
    "huile_de_noix": ("Huile de noix", "huile_jarre", "c8941c e8bc48 6c4828", 3, .85, 1.1, 0, None, 1.0, "cuisine commerce", "Tirée des cerneaux sous la presse et vendue en petites jarres."),
    "beurre": ("Beurre", "cire", "f8dc68 fceca0 c8a438", 1, 1.1, 1.2, 0, None, .5, "cuisine commerce", "Baratté à la ferme dans la crème du matin, puis moulé en motte."),
    "creme": ("Crème", "bocal", "fcf4dc fffaec a4845c", 2, .8, 1.25, 0, None, .5, "cuisine commerce", "Levée à la louche sur le lait reposé, vendue par les fermières."),
    "lait": ("Lait", "huile_jarre", "f8f8f4 ffffff 8c98ac", 4, 1.0, 1.25, 0, None, 1.0, "cuisine alchimie", "Trait à l'aube dans les étables et les enclos à chèvres."),
    "ufs": ("Œufs", "oeuf", "e8c4a0 f8e4cc a4744c", 2, .9, 1.0, 0, "nature", .3, "cuisine alchimie", "Ramassés chaque matin dans la paille des poulaillers."),
    "fromage_frais": ("Fromage frais", "gelee", "f8f6ea fffef6 b4a878", 3, .8, 1.3, 0, None, .4, "cuisine commerce", "Caillé du jour égoutté en faisselle chez les chevriers, vendu au marché."),
    "fromage_affine": ("Fromage affiné", "cire", "e4b448 f4d478 8c5c28", 3, .9, 1.45, 1, None, 1.2, "cuisine commerce", "Meule retournée des mois dans une cave fraîche de la ferme."),
}


def condiments(x):
    nom, forme, c, va, lo, ep, rg, el, poids, usages, ph = CONDIMENTS[x["id"][len("cond_"):]]
    return fiche(nom, forme, cols(c), P(va, lo, ep, .3 + h(x["id"], 6) * .1, False), rar(rg), el,
                 (6, 0, 30, 15 + rg * 20, 35), poids, usages, ph)


# ============================================================ Faune
# animal : (robe, ventre/marques, sombre, chair, cuir tanné, long, épais, variante, élément, poids viande, habitat)
ANIMAUX = {
    "sanglier": ("4c3a2c 7c6450 1c140e", "9c3438", "6c4428", 1.0, 1.25, 1, "terre", 2.5, "en fouillant les sous-bois boueux"),
    "cerf": ("8c5c34 c8a474 3c2414", "842428", "9c6434", 1.2, 1.05, 2, "nature", 2.5, "à l'affût au bord des clairières au crépuscule"),
    "biche": ("a8784c d8bc90 4c3420", "8c2c30", "b07c48", 1.15, .9, 3, "nature", 2.0, "en approchant les hardes sous le vent"),
    "lapin": ("9c8c7c e8e0d4 4c4038", "e09c94", "c8a888", .65, .8, 1, "nature", .5, "au collet près des terriers des talus"),
    "lièvre": ("b49060 ecdcc0 2c2018", "a44c48", "bc9468", .85, .7, 4, "vent", .7, "à l'arc dans les labours, au lever du jour"),
    "renard roux": ("c85c1c f4ece0 2c1810", "a8504c", "b8602c", 1.05, .75, 2, "feu", .8, "au piège près des poulaillers"),
    "loup gris": ("6c6c70 bcbcbc 242428", "742830", "5c5c60", 1.25, 1.0, 3, "ombre", 1.8, "lors de battues dans les landes, jamais seul"),
    "ours brun": ("5c3418 8c5c34 241408", "8c2c24", "6c3c1c", 1.1, 1.5, 4, "terre", 4.0, "à l'épieu, près des tanières et des ruches éventrées"),
    "blaireau": ("5c5c5c ecece4 141414", "a44440", "7c6c60", .8, 1.2, 2, "terre", .9, "de nuit, à la sortie des terriers"),
    "chèvre sauvage": ("a89474 e4d8c0 4c3c2c", "a43c3c", "b08c60", .95, .95, 4, "vent", 1.6, "en grimpant les éboulis à sa suite"),
    "mouflon": ("8c4c24 e8dcc4 2c1c10", "983434", "94582c", 1.05, 1.1, 1, "terre", 1.8, "à longue portée sur les crêtes sèches"),
    "bouquetin": ("7c6448 c4b090 342418", "8c3030", "846844", 1.1, 1.15, 2, "vent", 1.9, "aux passages étroits des hautes parois"),
    "daim": ("bc7c40 f4ece0 4c2c14", "983430", "c08850", 1.05, .85, 4, "nature", 1.8, "dans les parcs forestiers retournés à la friche"),
    "élan": ("4c3020 8c7058 1c1008", "7c2024", "503424", 1.45, 1.3, 1, "nature", 4.0, "dans les marais boisés, à plusieurs chasseurs"),
    "bison": ("442818 7c5030 180c04", "842c20", "5c3418", 1.2, 1.45, 2, "terre", 5.0, "en isolant une bête à l'écart du troupeau"),
    "aurochs": ("241814 645040 d8ccb0", "741c1c", "3c241c", 1.35, 1.4, 3, "terre", 5.5, "avec des fosses et de longues lances, dans les plaines"),
    "mouton sauvage": ("d8ccb4 f4ecdc 8c7c64", "b4545c", "d0b48c", .85, 1.15, 3, None, 1.5, "en rabattant les bêtes contre les murets"),
    "cheval sauvage": ("8c4820 d4a470 1c1008", "8c202c", "844c28", 1.55, 1.05, 4, "vent", 3.5, "au lacet dans les grandes prairies"),
    "écureuil": ("b8481c f8e4cc 6c2408", "bc6c64", "c87040", .6, .65, 3, "nature", .2, "à la fronde dans les hautes branches"),
    "belette": ("a86830 fcf8ec 4c2808", "b45c58", "a87448", 1.3, .6, 2, "vent", .2, "au petit piège le long des murs de pierre"),
    "hérisson": ("6c5844 d8c4a4 2c2014", "c07c74", "8c7460", .6, 1.3, 4, "poison", .3, "à la main, sous les tas de feuilles"),
    "putois": ("2c2018 c8a878 100c08", "a04c4c", "4c3828", 1.2, .7, 4, "poison", .4, "au piège près des granges, en retenant son souffle"),
    "lynx": ("c4945c ecdcc0 2c1c10", "943c38", "c49c6c", 1.15, 1.1, 1, "ombre", 1.6, "après des jours de pistage dans la neige"),
    "puma": ("c48c50 e8d0a8 5c3818", "8c2c2c", "c89058", 1.4, 1.2, 2, "vent", 2.2, "à l'affût sur les corniches, l'arme prête"),
    "faisan": ("a84c1c 1c6c54 e8c068", "c8847c", "", 1.35, .8, 1, "feu", .8, "au chien d'arrêt dans les haies"),
    "perdrix": ("a48c6c bc4c2c 7c848c", "c47470", "", .7, 1.0, 2, "terre", .5, "au filet dans les chaumes"),
    "canard colvert": ("7c6450 147c4c f8c428", "983c40", "", .9, 1.1, 3, "eau", .8, "à l'affût dans les roseaux à l'aube"),
    "oie sauvage": ("8c8478 e4e0d8 f08c34", "9c3c3c", "", 1.2, 1.2, 4, "vent", 1.4, "au passage des grands vols d'automne"),
    "corbeau": ("141418 2c3458 4c4c5c", "6c1c24", "", 1.1, .9, 1, "ombre", .4, "près des champs de bataille et des gibets"),
    "buse": ("6c4424 e0d0ac 2c1808", "84302c", "", 1.15, 1.15, 2, "vent", .6, "à l'arc quand elle guette sur un piquet"),
    "faucon": ("4c5868 e8e4d8 f4c430", "80282c", "", 1.25, .7, 3, "foudre", .5, "en visant au retour de ses piqués"),
    "aigle": ("4c3018 c89434 f4d868", "74201c", "", 1.5, 1.3, 4, "foudre", 1.2, "près des aires accrochées aux falaises"),
    "hibou": ("9c6c3c ecd8b0 f08c14", "8c3834", "", .85, 1.3, 3, "ombre", .5, "de nuit, à la lueur d'une lanterne sourde"),
    "pigeon ramier": ("7c889c d8c4cc 2c8c70", "8c2838", "", .65, .9, 4, None, .3, "à l'affût sous les chênes à l'heure du repos"),
    "héron cendré": ("8c98a8 f4f4f0 24242c", "a45450", "", 1.55, .65, 1, "eau", .9, "en rampant le long des berges"),
    "mouette": ("e8ecf0 8c9cac e8b41c", "a86460", "", .95, .75, 4, "eau", .4, "au filet sur les quais de Mareval"),
    "dinde sauvage": ("3c2c1c 8c5c2c d83c34", "d49c8c", "", 1.0, 1.45, 2, "terre", 2.0, "en imitant son cri à la lisière des bois"),
    "grue": ("a4a8ac 2c2c30 d82c28", "983c3c", "", 1.6, .8, 2, "vent", 1.3, "à la fronde dans les prés marécageux"),
    "vautour": ("4c3c30 d8c8a8 c87868", "74343c", "", 1.3, 1.5, 3, "poison", 1.4, "près des charognes qu'il dépèce"),
    "cigogne": ("f4f4ec 14141c e8401c", "b46c60", "", 1.45, .95, 3, "vent", 1.2, "au bord des nids perchés sur les vieilles tours"),
}


def faune(x):
    i, a, lv = x["id"], x["animal"], x["niveau"]
    robe, chair, cuir, lo, ep, va, el, pv, hab = ANIMAUX[a]
    c = cols(robe)
    pre = i.split("_" + slug(a))[0]
    base_lv = lv - (1 if x["source"] == "transfo" else 0)
    rg = 1 if base_lv >= 5 else 0
    det = .25 + h(a, 8) * .1
    n = list(ANIMAUX).index(a)
    d_a = de(a)
    if i.startswith("viande_"):
        gras = "f4e4d0" if ep > 1 else "ecc8b8"
        return fiche(f"Viande {d_a}", "viande", [rgb(chair), rgb(gras), c[0]], P(va, lo, ep, det), rar(rg), el,
                     (8, 0, 35, 10, int(40 + ep * 20)), pv, "cuisine commerce",
                     f"Découpée sur {'une' if a in FEM else 'un'} {a} {'abattue' if a in FEM else 'abattu'} {hab}.")
    art = ("l'" + a) if a[0] in "aeiouéèœ" else (("la " if a in FEM else "le ") + a)
    if i.startswith("peau_"):
        return fiche(f"Peau {d_a}", "peau", c, P(va, lo, ep, det + .2), rar(rg), el, (int(15 + ep * 15), 0, 70, 12, 10), round(pv * .9, 2),
                     "tannerie commerce", f"Levée au couteau sur la dépouille : {art} se chasse {hab}.")
    if i.startswith("cuir_"):
        k = rgb(cuir)
        return fiche(f"Cuir {d_a}", "cuir_roule", [k, clair(k, .28), c[2]], P(va % 4 + 1, lo, ep, det), rar(rg), el,
                     (int(25 + ep * 22), 0, int(85 - ep * 18), 14, 0), round(pv * .5, 2), "tannerie couture",
                     f"Obtenu à la tannerie : la peau {d_a} est écharnée, trempée au tan d'écorce puis assouplie à l'huile.")
    if i.startswith("fourrure_"):
        return fiche(f"Fourrure {d_a}", "fourrure", [c[0], c[1], clair(c[2], .1)], P(va, lo, ep, det + .25), rar(rg), el,
                     (12, 0, 75, 10, 20), round(pv * .5, 2), "couture tannerie commerce",
                     f"Prélevée d'hiver, quand le poil est dense, sur {art} que l'on chasse {hab}.")
    if i.startswith("os_oiseau_"):
        iv = mix(rgb("ece4d0"), c[1], .22)
        return fiche(f"Os d'oiseau ({a})", "os_long", [iv, clair(iv, -.2), c[0]], P(va, lo * .95, ep * .62, det), rar(rg), el,
                     (30, 20, 25, 25, 0), round(pv * .12 + .05, 2), "alchimie decoration",
                     f"Nettoyé et séché après le repas, sur {art} {'prise' if a in FEM else 'pris'} {hab}.")
    if i.startswith("os_"):
        iv = mix(rgb("e8dcc0"), c[0], .12 + (n % 4) * .06)
        return fiche(f"Os {d_a}", "os_long", [iv, clair(iv, -.18), c[0]], P(va, lo, ep * 1.1, det), rar(rg), el,
                     (int(35 + ep * 25), 15, 12, 18, 0), round(pv * .35, 2), "forge alchimie decoration",
                     f"Récupéré au dépeçage puis bouilli et gratté ; {art} se trouve {hab}.")
    if i.startswith("croc_"):
        iv = mix(rgb("f2ead4"), c[1], .15)
        return fiche(f"Croc {d_a}", "croc", [iv, mix(rgb("a8545c"), c[0], .3), mix(iv, c[2], .5)], P(va, lo, ep, det), rar(rg), el,
                     (int(45 + ep * 20), int(35 + lo * 25), 6, 20, 0), round(pv * .05 + .03, 2), "forge decoration enchantement",
                     f"Arraché à la mâchoire {d_a} à la pince, une fois la bête abattue {hab}.")
    if i.startswith("plume_"):
        return fiche(f"Plume {d_a}", "plume", [c[0], c[1], c[2]], P(va, lo, ep, det + .2), rar(rg), el, (5, 8, 80, 30, 0), 0.05,
                     "couture decoration commerce", f"Ramassée au pied des perchoirs ou prise sur {art} {'chassée' if a in FEM else 'chassé'} {hab}.")
    bec = {"corbeau": "24242c", "aigle": "e8b424", "faucon": "8c98a4", "buse": "a89878", "hibou": "5c5444", "vautour": "d8cca8",
           "héron cendré": "e0a83c", "cigogne": "e8481c", "mouette": "f0c020", "canard colvert": "d8b828", "oie sauvage": "f08838",
           "grue": "8c8c60", "faisan": "d4c49c", "perdrix": "c83c2c", "pigeon ramier": "e89480", "dinde sauvage": "c4a478"}[a]
    if i.startswith("griffe_"):
        serre = mix(rgb(bec), rgb("2c241c"), .55)
        return fiche(f"Griffe {d_a}", "griffe", [serre, mix(c[2], rgb("c8a878"), .4), clair(serre, .35)], P(va, lo, ep * .9, det), rar(rg), el,
                     (40, int(35 + lo * 25), 10, 22, 0), 0.08, "forge decoration enchantement",
                     f"Détachée des serres : {art} s'approche {hab}.")
    assert i.startswith("bec_"), i
    return fiche(f"Bec {d_a}", "bec", [rgb(bec), mix(rgb(bec), c[2], .4), c[0]], P(va, lo, ep, det), rar(rg), el,
                 (48, int(20 + lo * 22), 8, 18, 0), 0.1, "decoration alchimie commerce",
                 f"Sectionné à la base et séché, sur {art} {'tuée' if a in FEM else 'tué'} {hab}.")


FEM = {"biche", "chèvre sauvage", "belette", "perdrix", "oie sauvage", "buse", "mouette", "dinde sauvage", "grue", "cigogne"}

# trophées : id : (nom, forme, couleurs, variante, long, épais, rang, élément, poids, stats, usages, provenance)
TROPHEES = {
    "bois_de_cerf": ("Bois de cerf", "ramure", "9c7448 d8c49c 5c3c20", 1, 1.1, .9, 0, "nature", 2.0, (62, 40, 15, 30, 0), "forge decoration commerce", "Ramassé au sol après la chute de printemps, ou pris sur un vieux mâle."),
    "corne_de_bouquetin": ("Corne de bouquetin", "corne", "6c5438 ac9068 2c2014", 2, 1.5, 1.0, 1, "vent", 1.5, (66, 35, 18, 32, 0), "forge decoration commerce", "Prise sur un bouc abattu au-dessus des derniers pâturages."),
    "corne_de_bison": ("Corne de bison", "corne", "2c241c 8c7c64 d8ccb0", 4, .75, 1.35, 1, "terre", 1.6, (68, 30, 15, 25, 0), "forge decoration commerce", "Sciée à la base sur un bison chassé dans les grandes plaines."),
    "defense_de_sanglier": ("Défense de sanglier", "defense", "ece0bc fcf4d8 8c6c40", 1, .8, 1.1, 0, "terre", .3, (64, 55, 8, 22, 0), "forge decoration enchantement", "Arrachée au boutoir d'un vieux solitaire, après une chasse à l'épieu."),
    "ramure_d_elan": ("Ramure d'élan", "ramure", "bca478 e8d8b0 745830", 4, 1.35, 1.45, 1, "nature", 5.0, (70, 35, 12, 40, 0), "decoration forge commerce", "Trophée pris dans les marais boisés, porté à deux jusqu'au camp."),
    "criniere_de_cheval": ("Crinière de cheval", "criniere", "3c2414 7c4c28 c89c64", 2, 1.3, 1.0, 0, "vent", .4, (8, 0, 88, 18, 0), "couture decoration", "Coupée aux ciseaux sur un cheval sauvage capturé au lacet."),
    "queue_de_renard": ("Queue de renard", "queue", "d4601c f8f0e4 2c140c", 1, 1.2, 1.25, 0, "feu", .3, (6, 0, 82, 20, 10), "couture decoration commerce", "Prélevée sur un renard pris au collet, et séchée tête en bas."),
    "uf_de_faisan": ("Œuf de faisan", "oeuf", "a4a46c c8c490 6c6438", 1, .85, .9, 0, "nature", .1, (10, 0, 5, 20, 60), "cuisine alchimie", "Déniché dans un nid au sol, au creux des hautes herbes."),
    "uf_d_aigle": ("Œuf d'aigle", "oeuf", "e8e0d0 fcf8ec a4603c", 3, 1.25, 1.3, 1, "foudre", .4, (20, 0, 5, 45, 75), "alchimie commerce cuisine", "Pris dans une aire à flanc de falaise, encordé, pendant que les parents chassent."),
    "foie_gras_sauvage": ("Foie gras sauvage", "foie", "d8b484 ecd4ac a46c54", 2, 1.0, 1.3, 1, None, .6, (4, 0, 30, 12, 70), "cuisine commerce", "Tiré d'une oie migratrice engraissée avant le grand départ d'automne."),
    "graisse_animale": ("Graisse animale", "cire", "ece4cc fcf8e8 c8a898", 2, .85, 1.3, 0, None, .8, (6, 0, 45, 8, 30), "cuisine tannerie alchimie", "Raclée sur les peaux fraîches au dépeçage, puis fondue et filtrée."),
    "moelle": ("Moelle", "os_long", "e4d4b4 c85c54 f4c89c", 4, .7, 1.45, 0, "sang", .5, (20, 0, 10, 25, 80), "cuisine alchimie", "Extraite en fendant les gros os d'un gibier cuit à la braise."),
    "nerf_de_cerf": ("Nerf de cerf", "corde", "d8c494 ecdcb4 946c44", 1, 1.3, .65, 0, "nature", .2, (30, 0, 85, 22, 0), "couture forge", "Décollé le long de l'échine puis séché, pour faire des cordes d'arc."),
    "tendon_d_ours": ("Tendon d'ours", "corde", "c8a474 dcc090 7c3c2c", 3, 1.0, 1.45, 1, "terre", .4, (48, 0, 78, 26, 0), "couture forge", "Prélevé aux pattes arrière d'un ours, battu puis effilé."),
    "vessie_de_sanglier": ("Vessie de sanglier", "bourse", "d4b0a0 e8ccbc 8c5c48", 2, .9, 1.2, 0, "eau", .2, (8, 0, 80, 10, 0), "tannerie alchimie commerce", "Vidée, gonflée et mise à sécher : une outre légère de chasseur."),
    "sang_frais": ("Sang frais", "fiole", "8c0c14 c4202c a88c64", 1, .9, 1.0, 0, "sang", .5, (0, 0, 0, 40, 75), "alchimie cuisine", "Recueilli dans un flacon à la saignée, avant qu'il ne fige."),
    "boyau": ("Boyau", "corde", "d8a4a0 ecc4bc a46c64", 4, .85, 1.0, 0, None, .3, (14, 0, 90, 12, 0), "couture cuisine", "Vidé, retourné et lavé à la rivière après le dépeçage."),
    "suif": ("Suif", "cire", "dcd4b0 f0eacc 9c8c5c", 4, 1.2, .8, 0, "feu", .7, (10, 0, 40, 10, 15), "alchimie tannerie commerce", "Graisse de ruminant fondue lentement, coulée en pains pour les chandelles."),
    "plume_de_paon": ("Plume de paon", "plume", "1c7c5c 2454b4 d8ac34", 2, 1.55, 1.15, 1, "arcane", .05, (5, 4, 80, 55, 0), "decoration couture enchantement", "Ramassée après la mue dans les jardins en ruine où ces oiseaux vivent libres."),
    "plume_de_faucon_doree": ("Plume dorée de faucon", "plume", "e8b830 fce480 8c5c10", 4, 1.25, .75, 3, "foudre", .05, (8, 20, 78, 75, 0), "enchantement decoration commerce", "Une seule plume sur de très vieux faucons ; on la trouve près des aires d'altitude."),
}


def trophees(x):
    nom, forme, c, va, lo, ep, rg, el, poids, base, usages, ph = TROPHEES[x["id"][len("trophee_"):]]
    return fiche(nom, forme, cols(c), P(va, lo, ep, .55, rg >= 2), rar(rg), el, base, poids, usages, ph)


# ============================================================ Pêche
# (forme, couleurs, variante, long, épais, rang, élément, poids, provenance)
PECHE = {
    "gardon": ("poisson", "8c9c8c dce4e0 d8442c", 1, .8, .8, 0, "eau", .3, "Pris à la ligne dans les eaux calmes des étangs, avec un peu de pain."),
    "carpe": ("poisson", "8c7430 d8b85c 5c441c", 2, .95, 1.45, 0, "eau", 1.8, "Ferrée au petit matin dans la vase des mares profondes."),
    "brochet": ("poisson", "4c6c34 c8cc8c e0d878", 3, 1.55, .75, 0, "nature", 2.0, "Leurré au vif en lisière des roseaux, là où il guette."),
    "truite": ("poisson", "7c7450 e4c49c c83c34", 4, 1.1, .85, 0, "eau", .7, "Pêchée à la mouche dans les torrents clairs descendus des hauteurs."),
    "saumon": ("poisson", "5c7484 f09880 2c3c4c", 1, 1.35, 1.1, 0, "eau", 2.5, "Harponné aux chutes de la Lénie pendant la remontée."),
    "perche": ("poisson", "7c8c34 ecd88c 1c2c14", 2, .85, 1.2, 0, "nature", .5, "Prise sous les pontons, reconnaissable à ses rayures."),
    "anguille": ("poisson", "3c3824 b4a45c 1c180c", 3, 1.6, .6, 0, "foudre", .8, "Relevée de nuit dans des nasses posées en travers des ruisseaux."),
    "sardine": ("poisson", "4c7c9c e8f0f4 8cbcd0", 4, .65, .65, 0, "eau", .1, "Ramenée par milliers dans les filets au large de Mareval."),
    "hareng": ("poisson", "5c6c84 d8e0e8 a8b4cc", 1, .9, .7, 0, "givre", .3, "Pêché au filet dérivant par les barques d'automne."),
    "maquereau": ("poisson", "14645c d4e0dc 0c241c", 2, 1.05, .75, 0, "eau", .5, "Attrapé à la traîne près des côtes, dos zébré encore vif."),
    "thon": ("poisson", "1c2c54 bcc4d4 f4cc2c", 3, 1.2, 1.5, 1, "vent", 6.0, "Capturé au harpon loin en mer, par plusieurs barques à la fois."),
    "morue": ("poisson", "a89868 e8e0c4 6c5c34", 4, 1.15, 1.25, 0, "givre", 2.0, "Remontée à la ligne de fond dans les eaux froides du large."),
    "bar": ("poisson", "68788c e4e8ec 3c4454", 1, 1.25, 1.0, 0, "vent", 1.2, "Pêché dans le ressac, au pied des rochers de Mareval."),
    "dorade": ("poisson", "a4b4bc ecdcb0 e8b41c", 2, .75, 1.5, 0, "lumiere", .9, "Prise sur les herbiers des criques ensoleillées."),
    "sole": ("poisson", "8c6c48 c4a47c 4c3420", 3, 1.0, .6, 0, "terre", .5, "Piquée dans le sable à marée basse, où elle se cache à plat."),
    "raie": ("aile_membrane", "6c5c4c d8ccbc 34281c", 2, 1.0, 1.5, 0, "eau", 3.0, "Remontée au chalut à main sur les fonds sableux."),
    "esturgeon": ("poisson", "4c5450 a4aca4 242a28", 4, 1.6, 1.3, 1, "arcane", 8.0, "Pêché rarement dans le lac central, devant l'Antique Couronne."),
    "silure": ("poisson", "2c3430 6c705c b4a878", 2, 1.45, 1.4, 1, "ombre", 9.0, "Arraché aux fosses du fleuve avec une ligne à gros os, la nuit."),
    "tanche": ("poisson", "3c5c24 a48c2c cc5c1c", 3, .9, 1.1, 0, "terre", .8, "Prise au ver dans les trous d'eau envasés."),
    "lamproie": ("tentacule", "6c6448 a89c78 8c2c28", 2, 1.55, .7, 1, "sang", .7, "Décrochée des rochers et des nasses pendant les grandes marées."),
    "crabe": ("crustace", "b4502c e88c54 3c1c10", 1, .7, 1.3, 0, "eau", .5, "Relevé dans des casiers appâtés au pied des falaises."),
    "homard": ("crustace", "24345c 4c6494 e86c2c", 2, 1.45, 1.1, 1, "eau", 1.0, "Piégé au casier entre les roches profondes."),
    "crevette": ("crustace", "ec8c74 fcc4b0 a83c2c", 3, 1.15, .6, 0, "eau", .05, "Poussée au haveneau dans les flaques de marée."),
    "moule": ("coquillage", "1c2440 4c5c8c e8a454", 1, 1.35, .75, 0, "eau", .1, "Décollée au couteau des rochers à marée basse."),
    "huitre": ("coquillage", "8c8878 d8d4c4 7c9484", 3, .9, 1.4, 0, "eau", .2, "Détachée des parcs et des rochers, fermée et lourde."),
    "calmar": ("tentacule", "d8a4b4 f4dce0 8c3c5c", 4, 1.3, .9, 0, "ombre", .7, "Attiré de nuit à la lanterne le long de la coque."),
    "poulpe": ("tentacule", "a43c4c e47c78 f4c8b8", 1, .9, 1.4, 0, "arcane", 1.5, "Délogé des creux de roche avec un crochet et un pot appât."),
    "meduse": ("gelee", "b49cec e4d8fc 6c4cbc", 4, 1.2, .9, 0, "poison", .6, "Cueillie à l'épuisette quand les courants les rabattent au port."),
    "algue": ("algue", "2c6c3c 6ca454 8c7c28", 2, 1.3, 1.0, 0, "eau", .3, "Arrachée aux rochers découverts par la marée."),
    "perle_d_huitre": ("perle", "f4e8e4 fffcf8 e0a8bc", 1, .85, 1.1, 2, "lumiere", .05, "Une huître sur des centaines en cache une, qu'on trouve en l'ouvrant au couteau."),
}


def peche(x):
    s = x["id"][len("poisson_"):]
    forme, c, va, lo, ep, rg, el, poids, ph = PECHE[s]
    noms = {"huitre": "Huître", "meduse": "Méduse", "perle_d_huitre": "Perle d'huître"}
    lv = x["niveau"]
    if rg == 0 and lv >= 7:
        rg = 1
    usages = {"perle_d_huitre": "decoration enchantement commerce", "meduse": "alchimie", "algue": "alchimie cuisine",
              "moule": "cuisine commerce", "lamproie": "cuisine alchimie"}.get(s, "cuisine commerce")
    base = (60, 5, 2, 55, 10) if s == "perle_d_huitre" else (12, 3 if forme == "poisson" else 8, 55, 15, 50)
    return fiche(noms.get(s, cap(s)), forme, cols(c), P(va, lo, ep, .3 + h(s, 7) * .1, s == "perle_d_huitre"), rar(rg), el,
                 base, poids, usages, ph)


# ============================================================ Dépouilles de monstres (catalogue générique)
# clé : (nom, genre, forme, couleurs, élément, rang max, stats, poids, usages, prélèvement)
MONSTRES = {
    "slime": {
        "gelee_verte": ("Gelée verte", "f", "gelee", "58c464 a0ec9c 24682c", "nature", (10, 0, 85, 40, 60), .5, "alchimie cuisine", "Recueillie à la louche sur la flaque que laisse un slime des prés"),
        "gelee_acide": ("Gelée acide", "f", "gelee", "c4dc1c f0fc6c 6c7c08", "poison", (8, 25, 80, 45, 10), .5, "alchimie", "Ramassée dans un pot de grès après la mort d'un slime qui ronge la pierre"),
        "noyau_gelatineux": ("Noyau gélatineux", "m", "noyau", "3c9c8c 88e0cc 184c44", "arcane", (30, 0, 55, 65, 45), .4, "alchimie enchantement", "Extrait du centre d'un slime, une fois sa masse retombée"),
        "mucus": ("Mucus", "m", "bocal", "a8c488 d4e4b8 6c7454", "eau", (2, 0, 90, 25, 30), .4, "alchimie tannerie", "Gratté sur les pierres où un slime s'est traîné ou a été abattu"),
        "gelee_de_givre": ("Gelée de givre", "f", "gelee", "8cd4f8 e0f8ff 3c78b0", "givre", (35, 5, 50, 60, 20), .6, "alchimie cuisine enchantement", "Découpée sur un slime des plateaux avant qu'elle ne durcisse"),
        "gelee_ardente": ("Gelée ardente", "f", "gelee", "f4641c ffb438 8c1c0c", "feu", (6, 10, 75, 60, 15), .5, "alchimie forge", "Saisie avec des pinces de fer sur un slime des coulées, encore brûlante"),
        "perle_visqueuse": ("Perle visqueuse", "f", "perle", "bcecc4 f0fff0 4c9c70", "eau", (40, 0, 30, 55, 25), .2, "enchantement commerce", "Trouvée en fouillant la masse d'un vieux slime, là où les débris se sont enrobés"),
    },
    "carapace": {
        "carapace": ("Carapace", "f", "carapace", "8c4c34 c4845c 3c1c14", "terre", (75, 20, 10, 15, 0), 3.0, "forge decoration", "Détachée au levier sur le dos d'une bête cuirassée"),
        "pince_de_crabe": ("Pince de crabe", "f", "pince", "c8502c ec9c6c 441c10", "eau", (60, 50, 8, 18, 30), 1.2, "cuisine forge", "Sectionnée à l'articulation sur un crabe géant des rivages"),
        "ecaille_chitineuse": ("Écaille chitineuse", "f", "ecaille", "54643c 8ca064 242c18", "terre", (62, 25, 25, 20, 0), .4, "forge couture", "Décollée une à une sur le flanc d'un grand insecte abattu"),
        "mandibule": ("Mandibule", "f", "mandibule", "3c1c10 7c4020 d8a058", "poison", (68, 70, 8, 15, 0), .7, "forge decoration", "Arrachée à la tête avec une tenaille, après la mort de la créature"),
        "antenne": ("Antenne", "f", "dard", "6c3c2c b47c54 e8c488", "vent", (20, 10, 70, 55, 0), .1, "alchimie enchantement", "Coupée au ras du front d'un insecte géant"),
        "plaque_de_coquille": ("Plaque de coquille", "f", "plaque_chitine", "c4b094 ecdcc4 7c5c48", "eau", (70, 15, 5, 22, 0), 1.8, "forge decoration", "Cassée sur la coquille d'un mollusque géant, le long des sutures"),
        "chitine_polie": ("Chitine polie", "f", "plaque_chitine", "1c4448 38807c b4e8d0", "vent", (72, 30, 22, 40, 0), 1.0, "forge couture decoration", "Prélevée sur les élytres lustrés d'un coléoptère de grande taille"),
    },
    "golem": {
        "eclat_de_golem": ("Éclat de golem", "m", "fragment_golem", "7c786c a8a494 58d8c0", "terre", (80, 40, 2, 40, 0), 2.0, "forge enchantement", "Ramassé parmi les blocs d'un golem effondré"),
        "c_ur_de_pierre": ("Cœur de pierre", "m", "coeur", "5c544c 8c8478 f8842c", "terre", (90, 5, 2, 70, 20), 3.0, "enchantement forge", "Dégagé à la masse dans la poitrine d'un golem abattu"),
        "noyau_runique": ("Noyau runique", "m", "noyau", "4c5460 8c98a8 3cf0e0", "arcane", (78, 0, 3, 90, 0), 1.5, "enchantement forge", "Descellé du logement gravé qui animait le golem"),
        "poussiere_de_roche": ("Poussière de roche", "f", "poudre_tas", "9c9488 c4bcae 645c50", "terre", (15, 0, 5, 10, 0), .6, "alchimie forge", "Balayée au pied d'un golem réduit en miettes"),
        "mousse_minerale": ("Mousse minérale", "f", "mousse", "6c8c5c a4bc8c c8d8e0", "nature", (25, 0, 40, 35, 40), .3, "alchimie decoration", "Raclée sur les épaules d'un golem resté longtemps immobile"),
        "cristal_de_golem": ("Cristal de golem", "m", "cristal", "54b8c8 a8ecf4 3c5c6c", "lumiere", (70, 35, 2, 82, 0), .9, "enchantement commerce", "Brisé sur l'échine d'un golem, là où la roche a cristallisé"),
        "fragment_d_ancien": ("Fragment d'ancien", "m", "eclat_rune", "8c7c5c c4b488 ffd44c", "arcane", (76, 20, 3, 75, 0), 1.2, "enchantement commerce", "Prélevé sur un golem taillé avant la Rupture, encore couvert de signes"),
    },
    "humanoide": {
        "haillon": ("Haillon", "m", "haillon", "7c6c58 a49478 4c3428", None, (5, 0, 75, 5, 0), .4, "couture", "Arraché à la tunique d'un brigand ou d'un errant vaincu"),
        "lame_ebrechee": ("Lame ébréchée", "f", "lame_brisee", "8c9094 bcc0c4 6c3c24", None, (60, 45, 15, 30, 0), 1.2, "forge commerce", "Récupérée dans la main d'un pillard tombé, bonne à refondre"),
        "insigne_de_bandit": ("Insigne de bandit", "m", "insigne", "8c6c34 c4a058 7c1c1c", None, (50, 5, 5, 20, 0), .2, "commerce decoration", "Décroché du col d'un bandit ; les gardes le paient comme preuve"),
        "bourse_trouee": ("Bourse trouée", "f", "bourse", "6c4428 946440 c8a444", None, (10, 0, 65, 5, 0), .3, "tannerie commerce", "Coupée à la ceinture d'un voleur, avec quelques piécettes coincées"),
        "parchemin_froisse": ("Parchemin froissé", "m", "parchemin", "d8c494 ecdcb4 8c2c24", "arcane", (3, 0, 50, 30, 0), .1, "enchantement commerce", "Trouvé dans la besace d'un guetteur : ordres, cartes ou dettes"),
        "talisman_use": ("Talisman usé", "m", "talisman", "6c7c6c a4b09c b8843c", "ombre", (30, 0, 20, 55, 10), .2, "enchantement decoration", "Retiré du cou d'un adversaire qui y tenait visiblement"),
        "fiole_vide": ("Fiole vide", "f", "fiole", "a8c8c4 d8ecea 8c6438", None, (20, 0, 2, 25, 0), .2, "alchimie commerce", "Glanée dans la ceinture d'un rôdeur, encore bouchée"),
        "bague_terne": ("Bague terne", "f", "anneau", "8c8878 b4b0a0 4c6c7c", None, (45, 0, 10, 45, 0), .1, "commerce enchantement", "Ôtée au doigt d'un maraudeur ; un bain de vinaigre révélerait l'argent"),
    },
    "serpent": {
        "ecaille_de_serpent": ("Écaille de serpent", "f", "ecaille", "3c7c54 7cb884 d8c858", "nature", (48, 20, 55, 22, 0), .1, "couture tannerie", "Détachée au couteau sur le dos d'un grand serpent"),
        "venin": ("Venin", "m", "fiole", "a4d414 d8fc5c 4c3c6c", "poison", (0, 0, 0, 55, 0), .2, "alchimie", "Trait en pressant les crochets au-dessus d'un flacon"),
        "croc_venimeux": ("Croc venimeux", "m", "croc", "e8e0c4 8cb428 7c3444", "poison", (50, 75, 8, 35, 0), .2, "forge alchimie", "Arraché à la pince, la poche à venin encore attachée"),
        "peau_de_serpent": ("Peau de serpent", "f", "peau", "6c7c34 c4b468 2c2c14", "nature", (30, 0, 88, 20, 0), .6, "tannerie couture commerce", "Levée d'un seul tenant sur un serpent fraîchement tué"),
        "uf_de_serpent": ("Œuf de serpent", "m", "oeuf", "d4dcb0 ecf4cc 6c8c3c", "nature", (8, 0, 30, 25, 55), .3, "alchimie cuisine", "Pris dans un nid tiède gardé par la mère"),
        "mue_de_serpent": ("Mue de serpent", "f", "cuir_roule", "c8c0a0 e8e4cc 8c8468", "vent", (8, 0, 92, 35, 0), .1, "alchimie enchantement", "Ramassée entre les pierres près du repaire qu'un serpent vient de quitter"),
        "glande_a_venin": ("Glande à venin", "f", "poche_venin", "8c5c9c b4d44c 4c244c", "poison", (4, 0, 40, 50, 20), .3, "alchimie", "Incisée avec soin derrière la mâchoire, sans la percer"),
    },
    "spectre": {
        "ectoplasme": ("Ectoplasme", "m", "ectoplasme", "9cecd4 e0fff4 3c8c7c", "ombre", (0, 0, 60, 80, 10), .1, "alchimie enchantement", "Recueilli dans un bocal de verre là où le spectre s'est dissipé"),
        "voile_spectral": ("Voile spectral", "m", "rouleau_tissu", "b4c4e4 e4ecfc 7468a8", "ombre", (10, 0, 90, 75, 0), .2, "couture enchantement", "Retenu par les doigts avant que le linceul du revenant ne s'efface"),
        "essence_d_ame": ("Essence d'âme", "f", "essence_orbe", "8cbcf8 e8f4ff 4c3cc0", "arcane", (0, 0, 0, 92, 35), .1, "enchantement alchimie", "Captée dans une lanterne scellée à l'instant où l'âme se libère"),
        "larme_de_fantome": ("Larme de fantôme", "f", "larme", "c4e8fc ffffff 6490d4", "eau", (25, 0, 10, 78, 30), .1, "alchimie enchantement", "Trouvée gelée au sol après le passage d'une âme en peine"),
        "brume_figee": ("Brume figée", "f", "bocal", "c0c4d0 e4e6ee 686c88", "vent", (12, 0, 45, 60, 0), .2, "alchimie", "Enfermée vivement dans un pot au-dessus des restes d'un spectre"),
        "chaine_fantome": ("Chaîne fantôme", "f", "chaine", "6c84a0 a8c4e0 58f0c8", "ombre", (55, 5, 35, 70, 0), 1.0, "enchantement forge decoration", "Laissée tombée par un revenant enchaîné, froide à brûler la peau"),
        "poussiere_d_ombre": ("Poussière d'ombre", "f", "cendre_urne", "3c3450 6c5c8c b498fc", "ombre", (5, 0, 5, 65, 0), .2, "alchimie enchantement", "Balayée à la plume à l'endroit exact où l'ombre s'est effondrée"),
    },
    "volant": {
        "aile_membraneuse": ("Aile membraneuse", "f", "aile_membrane", "5c3444 9c6470 24141c", "vent", (15, 15, 80, 22, 0), .6, "couture alchimie", "Tranchée à l'épaule sur une grande chauve-souris ou un drake"),
        "plume_vive": ("Plume vive", "f", "plume", "d4501c f8b428 2c5c8c", "vent", (8, 10, 78, 45, 10), .05, "couture decoration enchantement", "Arrachée au plumage d'une créature ailée, encore chatoyante"),
        "duvet": ("Duvet", "m", "laine", "d8d0c8 f4f0ea a89c94", "vent", (2, 0, 90, 10, 10), .1, "couture", "Récolté à pleines mains dans les nids abandonnés des monstres volants"),
        "griffe_de_rapace": ("Griffe de rapace", "f", "griffe", "3c2c20 8c6c48 d8b470", "vent", (55, 68, 10, 25, 0), .2, "forge decoration", "Désarticulée à la serre d'un rapace géant"),
        "il_de_chauve_souris": ("Œil de chauve-souris", "m", "oeil", "d8a8b0 8c1c2c 180810", "ombre", (5, 0, 30, 55, 35), .05, "alchimie", "Cueilli à la cuillère sur une chauve-souris des cavernes"),
        "poussiere_d_aile": ("Poussière d'aile", "f", "poudre_tas", "c8a4d8 ecd4f4 f8e070", "arcane", (2, 0, 10, 62, 0), .05, "alchimie enchantement", "Secouée au-dessus d'un linge depuis les ailes d'un grand papillon de nuit"),
        "bec_acere": ("Bec acéré", "m", "bec", "d8a42c f4cc60 3c2c18", "vent", (60, 62, 6, 18, 0), .3, "forge decoration", "Brisé à la base du crâne d'un oiseau prédateur monstrueux"),
    },
    "bete": {
        "griffe": ("Griffe", "f", "griffe", "4c3c30 8c7058 ecdcb8", "terre", (55, 65, 10, 18, 0), .2, "forge decoration", "Arrachée à la patte d'une bête sauvage devenue féroce"),
        "croc": ("Croc", "m", "croc", "f0e4c4 b05c5c 7c6440", "sang", (58, 68, 6, 18, 0), .2, "forge enchantement", "Déchaussé de la gueule à coups de maillet et de ciseau"),
        "poil_reche": ("Poil rêche", "m", "criniere", "5c4838 8c7460 2c2018", None, (10, 5, 75, 8, 0), .1, "couture", "Coupé en touffes sur l'échine d'un animal monstrueux"),
        "bave": ("Bave", "f", "bocal", "d8dcc8 f4f6e8 9c8c68", "poison", (0, 0, 80, 20, 20), .2, "alchimie", "Recueillie dans un pot sous la gueule d'une bête terrassée"),
        "peau_tannable": ("Peau tannable", "f", "peau", "8c6444 b48c64 4c2c1c", None, (38, 0, 70, 10, 10), 2.0, "tannerie couture", "Écorchée proprement sur le flanc, là où les coups ont épargné le cuir"),
        "os_de_bete": ("Os de bête", "m", "os_long", "dcd0b0 ece4cc a48c64", "terre", (60, 15, 10, 18, 0), .9, "forge alchimie", "Dégagé de la carcasse d'un grand prédateur"),
        "queue_touffue": ("Queue touffue", "f", "queue", "9c6c3c ecd8b4 3c2414", "vent", (6, 0, 82, 15, 15), .5, "couture decoration commerce", "Tranchée au bas du dos d'une bête à fourrure"),
        "il_de_bete": ("Œil de bête", "m", "oeil", "e0d8c0 d89c14 1c1008", "nature", (5, 0, 30, 45, 40), .1, "alchimie", "Prélevé à la cuillère avant que le regard ne se voile"),
    },
}
# palier : (suffixe m, suffixe f, mot de provenance)
PALIERS = [("commun", "commune", "un individu ordinaire"), ("robuste", "robuste", "un spécimen vigoureux"),
           ("rare", "rare", "un individu rare, marqué de couleurs inhabituelles"),
           ("ancien", "ancienne", "un très vieil individu, craint de toute la région")]
PAL_ACCENT = [None, "7c6c5c", "3c9cf0", "f0b42c"]
TRES_PRECIEUX = {"c_ur_de_pierre", "noyau_runique", "fragment_d_ancien", "essence_d_ame", "noyau_gelatineux", "glande_a_venin",
                 "cristal_de_golem", "voile_spectral", "larme_de_fantome", "chaine_fantome"}


def monstre(x):
    sil = x["animal"]
    m = re.match(rf"mst_{sil}_(.+)_(commun|robuste|rare|ancien)$", x["id"])
    cle, pal = m.group(1), ["commun", "robuste", "rare", "ancien"].index(m.group(2))
    nom, g, forme, c, el, base, poids, usages, ph = MONSTRES[sil][cle]
    c = cols(c)
    f = 1 if g == "f" else 0
    if pal == 1:
        c = [clair(c[0], -.18), clair(c[1], -.10), mix(c[2], rgb(PAL_ACCENT[1]), .35)]
    elif pal == 2:
        c = [mix(c[0], rgb(PAL_ACCENT[2]), .25), clair(c[1], .18), mix(c[2], rgb(PAL_ACCENT[2]), .7)]
    elif pal == 3:
        c = [mix(clair(c[0], -.28), rgb("3c1c4c"), .2), mix(c[1], rgb(PAL_ACCENT[3]), .35), rgb(PAL_ACCENT[3])]
    rg = [0, 0, 1, 3 if cle in TRES_PRECIEUX else 2][pal]
    if cle in TRES_PRECIEUX and pal in (1, 2):
        rg = pal
    base = tuple(min(100, int(v * [0.8, 0.95, 1.05, 1.15][pal])) for v in base)
    return fiche(f"{nom} ({PALIERS[pal][f]})", forme, c,
                 P(pal + 1, [.85, 1.0, 1.15, 1.35][pal], [.85, 1.2, .95, 1.3][pal], [.2, .45, .7, 1.0][pal], pal == 3),
                 rar(rg), el, base, round(poids * [.8, 1.1, 1.0, 1.4][pal], 2), usages,
                 f"{ph}. Vu sur {PALIERS[pal][2]}.")


# ============================================================ Essences et cœurs élémentaires
# élément : (complément, couleurs, forme du cœur, stats d'affinité, variante, lieu de chasse, coffre)
ELEMS = {
    "feu": ("de feu", "e8400c ff9c24 ffe060", "les créatures de braise des Cendres Vives", "les coffres scellés des forges effondrées de Brasillon"),
    "givre": ("de givre", "5cbcf4 bcecff ffffff", "les bêtes de glace de la Couronne Blanche", "les coffres pris dans la glace près de Vigile-sur-Neige"),
    "foudre": ("de foudre", "f4d81c fff884 7c5cf0", "les créatures chargées d'orage des crêtes", "les coffres des tours de guet frappées par la foudre"),
    "terre": ("de terre", "8c5c2c c49454 68a848", "les golems et les fouisseurs du Col Noir", "les coffres enfouis au fond des galeries de Cruxmont"),
    "eau": ("d'eau", "1464c8 4cb4e8 b4f4f0", "les monstres des marées et du fleuve", "les coffres d'épaves au large de Mareval"),
    "vent": ("de vent", "9ce4c4 e4fcf0 4cac8c", "les créatures ailées des plateaux", "les coffres nichés dans les ruines perchées"),
    "lumiere": ("de lumière", "fce488 fffce4 f0b02c", "les gardiens radieux des sanctuaires", "les reliquaires des chapelles d'Auréval"),
    "ombre": ("d'ombre", "3c1c64 8454c4 140824", "les spectres de Brume-Noire", "les coffres des caveaux oubliés sous les tourbières"),
    "nature": ("de nature", "2c9c3c 8cdc4c ecf07c", "les bêtes-racines de la Sylve Grise", "les coffres repris par les racines au fond des bois"),
    "arcane": ("d'arcane", "a42ce4 e47cfc 4ce8f8", "les constructions runiques de Sablerune", "les coffres gravés des bibliothèques ensablées"),
    "sang": ("de sang", "a00818 e4303c 4c0008", "les grands prédateurs gorgés de sang", "les coffres d'autels abandonnés"),
    "poison": ("de poison", "7cac0c c4ec1c 64247c", "les serpents et les insectes venimeux", "les coffres moisis des apothicaireries englouties"),
}


def essences(x):
    i = x["id"]
    if i == "braise_pure":
        return fiche("Braise pure", "braise", cols("d8500c ffac34 3c2018"), P(2, .9, 1.0, .4, True), "rare", "feu",
                     (20, 0, 0, 70, 0), 0.4, "forge enchantement",
                     "Tirée à la pince du cœur d'un foyer de créature ardente, puis gardée dans un pot de terre rempli de cendre.")
    coeur = i.startswith("coeur_")
    el = i.rsplit("_", 1)[1]
    comp, c, chasse, coffre = ELEMS[el]
    c = cols(c)
    n = list(ELEMS).index(el)
    if coeur:
        return fiche(f"Cœur élémentaire {comp}", "coeur_elementaire", c, P(n % 4 + 1, .85 + (n % 5) * .1, .9 + (n % 3) * .2, .85, True),
                     "legendaire", el, (55, 15, 5, 95, 30), 2.0, "enchantement forge", f"Repose dans {coffre} ; presque jamais ailleurs.")
    grade = i.split("_")[2]
    g = ["mineure", "pure", "majeure", "ancienne"].index(grade)
    forme = ["fiole", "bocal", "essence_orbe", "essence_orbe"][g]
    cc = [mix(c[0], rgb("b4b4bc"), .25), c[1], rgb("a47c4c")] if g == 0 else [c[0], c[1], rgb("d8d4c4") if g == 1 else c[2]]
    if g == 3:
        cc = [clair(c[0], -.3), c[1], rgb("ffd048")]
    return fiche(f"Essence {grade} {comp}", forme, cc,
                 P((n + g) % 4 + 1, .85 + g * .14 + (n % 3) * .03, .8 + g * .16, .25 + g * .25, g >= 2),
                 rar(g), el, (0, 0, 0, 45 + g * 13, 10 + (10 if el in ("nature", "sang", "eau") else 0)), 0.2 + g * .1,
                 "enchantement alchimie",
                 ["Recueillie en petite dose sur ", "Distillée sur place à partir des restes de ", "Drainée des plus puissants parmi ",
                  "Arrachée aux doyens, maîtres parmi "][g] + chasse + ".")


# ============================================================ Réactifs
# (forme, couleurs, variante, long, épais, rang, élément, poids, usages, provenance)
REACTIFS = {
    "acide": ("fiole", "c8e83c e8fc8c 6c6c6c", 3, 1.0, .9, 0, "poison", .4, "alchimie forge", "Acheté en flacon épais chez l'apothicaire, pour décaper et dissoudre."),
    "alcool_pur": ("fiole", "dcecf4 ffffff a47444", 1, 1.3, 1.0, 0, "feu", .4, "alchimie cuisine", "Distillé deux fois à partir de grain ou de fruits tombés, au bord des fermes."),
    "sel_de_mercure": ("bocal", "c4c8d4 eef0f8 6c2c34", 2, .9, .9, 1, "poison", .8, "alchimie enchantement", "Vendu scellé par de rares marchands, tiré des roches rouges chauffées."),
    "soufre": ("poudre_tas", "f0dc1c fcf46c a89408", 4, 1.1, 1.0, 0, "feu", .4, "alchimie forge", "Gratté sur les croûtes jaunes autour des fumerolles des Cendres Vives."),
    "salpetre": ("sel_tas", "ecece0 fcfcf4 a8a48c", 4, 1.1, .8, 0, "foudre", .4, "alchimie cuisine", "Acheté au sac ; on le racle d'ordinaire sur les murs des vieilles caves."),
    "charbon_actif": ("poudre_tas", "1c1c1e 3c3c40 6c6c74", 1, .9, 1.3, 0, "ombre", .3, "alchimie forge", "Bois calciné en meule couverte puis concassé, près des coupes forestières."),
    "cire_d_abeille": ("cire", "e8a81c f8cc54 8c5c10", 2, 1.0, 1.1, 0, "nature", .5, "alchimie couture decoration", "Fondue et passée au linge chez les ciriers, à partir des rayons vidés."),
    "resine_de_pin": ("seve_pot", "c8741c ec9c34 6c4420", 1, .9, 1.0, 0, "nature", .5, "alchimie forge tannerie", "Récoltée dans des godets sous des entailles faites aux pins."),
    "resine_d_ambre": ("bocal", "d88008 fcb028 7c3c04", 4, 1.2, 1.1, 1, "lumiere", .6, "alchimie enchantement commerce", "Achetée aux colporteurs qui fouillent les souches fossiles."),
    "seve_d_erable": ("seve_pot", "ecd4a0 f8ecc8 b47434", 3, 1.15, .9, 0, "nature", .6, "alchimie cuisine", "Recueillie au goutte à goutte sur les érables percés au dégel."),
    "seve_rouge": ("seve_pot", "a41c1c d8443c 5c2c1c", 2, 1.3, 1.2, 0, "sang", .6, "alchimie enchantement", "Tirée d'arbres à sève sombre, chez les herboristes qui en gardent le secret."),
    "latex": ("seve_pot", "ece8dc fcfaf2 8c9c6c", 4, .8, 1.3, 0, "eau", .5, "alchimie couture", "Saigné sur des tiges et des troncs laiteux, puis gardé à l'abri de l'air."),
    "goudron": ("huile_jarre", "14100c 342c24 6c4c2c", 2, .9, 1.4, 0, "ombre", 1.5, "tannerie forge", "Acheté aux calfats du port, cuit de souches résineuses."),
    "huile_de_lin": ("fiole", "d8a82c f4cc5c 8c7444", 2, 1.15, 1.2, 0, "nature", .6, "alchimie tannerie decoration", "Pressée de la graine de lin dans les fermes qui filent la fibre."),
    "huile_de_poisson": ("huile_jarre", "c48c2c e0b054 4c5c64", 4, .75, .9, 0, "eau", .8, "tannerie alchimie", "Vendue par les pêcheurs, rendue des foies et des têtes chauffés."),
    "colle_d_os": ("bocal", "c4944c dcb474 5c3c24", 3, .8, 1.3, 0, None, .7, "forge decoration", "Os longuement bouillis par les fermières et les luthiers, figés en gelée."),
    "gomme_arabique": ("pierre_bloc", "d89444 f0bc74 8c5424", 3, .65, .8, 0, "terre", .3, "alchimie cuisine decoration", "Achetée en larmes durcies aux caravanes venues de Sablerune."),
    "sable_fin": ("poudre_tas", "e4cc94 f4e4bc b49c64", 2, 1.3, .7, 0, "terre", 1.0, "forge decoration", "Tamisé sur les berges et les dunes, ramassé au seau."),
    "verre_brut": ("pierre_bloc", "8cccb4 ccf0e0 4c8c74", 4, .9, .75, 0, "lumiere", .9, "alchimie decoration", "Acheté en lopins aux verriers, ou tiré des sables fondus."),
    "argile": ("pierre_bloc", "a46448 bc8060 6c3c2c", 2, 1.0, 1.45, 0, "terre", 1.5, "decoration forge", "Bêchée à la motte dans les berges humides de la Lénie."),
    "kaolin": ("poudre_tas", "f4f0e8 fffcf6 c4bcac", 3, .8, 1.4, 0, "terre", .8, "decoration alchimie", "Extrait en poudre blanche de petites carrières et vendu aux potiers."),
    "cendre_fine": ("cendre_urne", "a4a09c c8c4c0 6c5c4c", 1, .9, .9, 0, "feu", .3, "alchimie tannerie couture", "Tamisée au fond des foyers de bois dur, et gardée au sec."),
    "tourbe": ("pierre_bloc", "34241a 54402c 7c6c3c", 1, 1.4, .9, 0, "terre", 1.2, "forge alchimie", "Découpée en briques à la bêche dans les marais de Brume-Noire."),
    "guano": ("poudre_tas", "c8bc94 e4dcbc 6c5c3c", 1, 1.0, 1.1, 0, "poison", .8, "alchimie", "Raclé au sol des grottes à chauves-souris, à la pelle."),
    "ocre": ("poudre_tas", "c4781c e49c34 8c440c", 4, .85, 1.2, 0, "terre", .6, "decoration couture", "Terre jaune lavée et broyée, vendue aux peintres par les marchands."),
    "indigo": ("poudre_tas", "243484 3c54b4 141c4c", 3, .9, .9, 1, "eau", .3, "couture decoration commerce", "Feuilles fermentées puis séchées en pâte, cultivées par des teinturiers."),
    "garance": ("racine", "a8382c d05c44 5c8c38", 2, 1.2, .85, 0, "sang", .3, "couture decoration", "Racine arrachée par les marchands teinturiers, pour le rouge des manteaux."),
    "gaude": ("gerbe", "c8c428 e8e064 6c8c34", 4, 1.4, .75, 0, "lumiere", .3, "couture decoration", "Coupée en tiges fleuries dans les friches, pour teindre en jaune."),
    "pastel": ("feuille", "5c8cac 9cc0d4 447c5c", 2, 1.15, 1.2, 0, "vent", .3, "couture decoration", "Feuilles achetées aux teinturiers, pilées en boules pour le bleu."),
    "cochenille": ("epice_bol", "8c0c3c c42464 e8b4c4", 4, .8, .9, 1, "sang", .15, "couture decoration commerce", "Insectes grattés sur les cactus de Sablerune puis séchés au soleil."),
}


def reactifs(x):
    forme, c, va, lo, ep, rg, el, poids, usages, ph = REACTIFS[x["id"][len("reactif_"):]]
    nom = {"acide": "Acide", "alcool_pur": "Alcool pur", "sel_de_mercure": "Sel de mercure", "soufre": "Soufre", "salpetre": "Salpêtre",
           "charbon_actif": "Charbon actif", "cire_d_abeille": "Cire d'abeille", "resine_de_pin": "Résine de pin", "resine_d_ambre": "Résine d'ambre",
           "seve_d_erable": "Sève d'érable", "seve_rouge": "Sève rouge", "huile_de_lin": "Huile de lin", "huile_de_poisson": "Huile de poisson",
           "colle_d_os": "Colle d'os", "gomme_arabique": "Gomme arabique", "sable_fin": "Sable fin", "verre_brut": "Verre brut",
           "cendre_fine": "Cendre fine"}.get(x["id"][len("reactif_"):], cap(x["id"][len("reactif_"):]))
    return fiche(nom, forme, cols(c), P(va, lo, ep, .4 + h(x["id"], 5) * .1, False), rar(rg), el,
                 (8, 0, 20, 40 + rg * 20, 0), poids, usages, ph)


# ============================================================ Cas particuliers d'origine
def origine(x):
    i = x["id"]
    if i == "bois_cendre":
        return fiche("Bois de cendre", "buche", cols("8c8680 c4bcb0 4c4844"), P(2, .9, .9, .3), "commun", None,
                     (38, 3, 55, 22, 0), 2.0, "forge decoration",
                     "Abattu à la hache dans les bosquets d'arbres gris qui entourent Mareval.")
    if i == "planche_cendre":
        return fiche("Planche de cendre", "planche", cols("aca498 ccc4b8 6c645c"), P(1, .9, .85, .25), "commun", None,
                     (42, 5, 50, 20, 0), 1.2, "forge decoration",
                     "Sciée à l'atelier de Mareval à partir de bois de cendre bien sec.")
    if i == "cuir_gris":
        return fiche("Cuir gris", "cuir_roule", cols("7c7874 9c9890 4c4844"), P(2, .85, .85, .3), "commun", None,
                     (30, 0, 70, 12, 0), 0.8, "tannerie couture",
                     "Peau de petit gibier sommairement tannée à la cendre, vendue ou trouvée dans les sacs des chasseurs.")
    if i == "cuir_tanne":
        return fiche("Cuir tanné", "cuir_roule", cols("8c5428 b47c48 4c2c14"), P(1, 1.0, 1.1, .5), "commun", None,
                     (40, 0, 68, 14, 0), 1.0, "tannerie couture commerce",
                     "Obtenu à l'atelier en repassant du cuir gris au tan d'écorce et à la graisse.")
    return None


FAMILLE = {"bois": bois, "planche": bois, "bois_enchante": bois, "minerai": metaux, "metal": metaux, "poudre": metaux,
           "pierre": pierres, "gemme": gemmes, "herbe": herbes, "fleur": fleur_champi, "champignon": fleur_champi,
           "cereale": cereales, "fibre": fibres, "tissu": fibres, "legume": legumes, "fruit": fruits, "condiment": condiments,
           "viande": faune, "cuir": faune, "fourrure": faune, "os": faune, "griffe": faune, "plume": faune,
           "trophee": trophees, "poisson": peche, "monstre": monstre, "essence": essences, "reactif": reactifs}


def construire():
    lignes = []
    for x in INV:
        f = origine(x) or FAMILLE[x["famille"]](x)
        base = f.pop("base")
        lignes.append(dict(id=x["id"], nom=f["nom"], forme=f["forme"], couleurs=f["couleurs"], params=f["params"],
                           rarete=f["rarete"], element=f["element"], stats=stats(base, x["niveau"], f["rarete"], x["id"]),
                           poids=f["poids"], usages=f["usages"], provenance=f["provenance"]))
    return lignes


# ============================================================ Écart visuel et contrôles
def ecart(a, b):
    """Écart visuel entre deux fiches de même forme (0 = même image)."""
    col = 0
    for poids, ca, cb in zip((1.0, .7, .45), a["couleurs"], b["couleurs"]):
        col += poids * sum((u - v) ** 2 * k for u, v, k in zip(ca, cb, (.3, .5, .2))) ** .5
    pa, pb = a["params"], b["params"]
    geo = (18 if pa["variante"] != pb["variante"] else 0) + 60 * abs(pa["long"] - pb["long"]) + \
        60 * abs(pa["epais"] - pb["epais"]) + 10 * abs(pa["detail"] - pb["detail"]) + (12 if pa["lueur"] != pb["lueur"] else 0)
    return col + geo


SEUIL = 24


def proches(lignes):
    groupes = collections.defaultdict(list)
    for m in lignes:
        groupes[m["forme"]].append(m)
    return [(a, b) for g in groupes.values() for k, b in enumerate(g) for a in g[:k] if ecart(a, b) < SEUIL]


def ecarter(lignes):
    """Sépare les rares paires trop proches en changeant la silhouette puis les proportions de la seconde."""
    groupes, n = collections.defaultdict(list), 0
    for m in lignes:
        g = groupes[m["forme"]]
        if any(ecart(a, m) < SEUIL for a in g):
            p0 = dict(m["params"])
            essais = [(dv, dl, de_) for dl, de_ in ((0, 0), (.22, -.18), (-.22, .18), (.3, .25), (-.3, -.22), (.45, 0), (0, .45))
                      for dv in (1, 2, 3, 0)]
            for dv, dl, de_ in essais:
                m["params"] = P((p0["variante"] - 1 + dv) % 4 + 1, p0["long"] + dl, p0["epais"] + de_, p0["detail"], p0["lueur"])
                if all(ecart(a, m) >= SEUIL for a in g):
                    break
            else:
                m["params"] = p0
            n += 1
        g.append(m)
    return n


def controler(lignes):
    brief = (R / "docs/materiaux/BRIEF.md").read_text(encoding="utf-8")
    formes = {f.strip() for l in re.findall(r"^\*\*(?:organique|mineral|vegetal)\*\* : (.+)$", brief, re.M) for f in l.split(",")}
    err = []
    if sorted(m["id"] for m in lignes) != sorted(x["id"] for x in INV) or len({m["id"] for m in lignes}) != len(lignes):
        err.append("identifiants manquants, en trop ou en double")
    for k, v in collections.Counter(m["nom"].lower() for m in lignes).items():
        if v > 1:
            err.append(f"nom en double : {k}")
    usages = set("forge couture tannerie alchimie cuisine enchantement decoration commerce".split())
    elements = {None, *"feu givre foudre terre eau vent lumiere ombre nature arcane sang poison".split()}
    signatures = collections.Counter()
    anciens = {x["id"]: x["nom"] for x in INV}
    for m in lignes:
        e = lambda t: err.append(f"{m['id']} : {t}")
        if m["forme"] not in formes: e(f"forme inconnue {m['forme']}")
        if len(m["couleurs"]) != 3 or any(len(c) != 3 or not all(isinstance(v, int) and 0 <= v <= 255 for v in c) for c in m["couleurs"]): e("couleurs invalides")
        if m["rarete"] not in RANG: e("rareté")
        if m["element"] not in elements: e("élément")
        if not 1 <= len(m["usages"]) <= 3 or not set(m["usages"]) <= usages: e("usages")
        if len(m["nom"]) > max(40, len(anciens[m["id"]]) + 2): e(f"nom trop long : {m['nom']}")
        if re.search(r"\bde [aeiouéèêœàâî]|\bde if\b", m["nom"], re.I) or "_" in m["nom"]: e(f"français du nom : {m['nom']}")
        if not all(0 <= v <= 100 for v in m["stats"].values()) or m["poids"] <= 0: e("stats ou poids")
        if not m["provenance"].endswith("."): e("provenance")
        signatures[json.dumps([m["forme"], m["couleurs"], m["params"]], sort_keys=True)] += 1
    doubles = sum(v - 1 for v in signatures.values() if v > 1)
    if doubles:
        err.append(f"{doubles} combinaisons (forme, couleurs, params) en double")
    # collisions avec les noms des drops rédigés par ailleurs
    noms = {m["nom"].lower() for m in lignes}
    for f in sorted((C / "monstres").glob("*.json")) + [C / "faune.json"]:
        if f.exists():
            try:
                for d in json.loads(f.read_text(encoding="utf-8")):
                    if d.get("nom", "").lower() in noms:
                        err.append(f"nom partagé avec {f.name} : {d['nom']}")
            except json.JSONDecodeError:
                print(f"(ignoré, en cours d'écriture : {f.name})")
    return err


def main():
    lignes = construire()
    ajustes = ecarter(lignes)
    err = controler(lignes)
    SORTIE.write_text("[\n" + ",\n".join(json.dumps(m, ensure_ascii=False) for m in lignes) + "\n]\n", encoding="utf-8")
    renommes = sum(m["nom"] != x["nom"] for m, x in zip(lignes, INV))
    print(f"{len(lignes)} fiches, {renommes} noms corrigés, {ajustes} paires trop proches écartées, {len(proches(lignes))} restantes")
    for titre, cle in (("rareté", "rarete"), ("forme", "forme")):
        c = collections.Counter(m[cle] for m in lignes)
        print(titre + " : " + ", ".join(f"{k} {v} ({100 * v / len(lignes):.1f} %)" if cle == "rarete" else f"{k} {v}" for k, v in c.most_common()))
    print(f"{len(err)} erreur(s)")
    print("\n".join(err[:40]))
    sys.exit(bool(err))


if __name__ == "__main__":
    main()
