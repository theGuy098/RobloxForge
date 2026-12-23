# -*- coding: utf-8 -*-
"""Génère src/shared/data/WeaponSkins.lua : 3 skins par arme (couleur, matière et reflet par pièce).

Skin 1 « Origine »   : palette de art/export/armes.json (celle du modèle Blender).
Skin 2 « Thème »     : lecture du NOM de l'arme (table THEME_PAR_ARME, relue arme par arme).
Skin 3 « Animation » : couleurs des effets de coup et de compétence de la catégorie (WeaponVfx, SkillVfx).

Les skins 2 et 3 sont éloignés de leurs voisins par une poussée dans l'espace Lab (séparer) : l'écart
minimal par rôle est imposé puis mesuré (python tools/gen_weapon_skins.py --audit). Les paliers de
rareté (visibles sur l'objet, sans particule) sont écrits dans le même fichier : une seule source.

Usage : python tools/gen_weapon_skins.py            écrit WeaponSkins.lua puis le met en forme (stylua)
        python tools/gen_weapon_skins.py --audit    écrit puis imprime le rapport de distinction
"""
import colorsys
import json
import math
import pathlib
import shutil
import subprocess
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
SORTIE = ROOT / "src/shared/data/WeaponSkins.lua"
ARMES = json.loads((ROOT / "art/export/armes.json").read_text(encoding="utf-8"))

# Code d'une lettre -> matière Roblox (le fichier Lua les recopie, WeaponSkin.lua les lit).
MATIERES = {
    "L": "Leather", "W": "Wood", "M": "Metal", "F": "Foil", "D": "DiamondPlate", "N": "Neon",
    "G": "Glass", "I": "Ice", "S": "Slate", "B": "Basalt", "R": "Granite", "P": "Marble",
    "C": "CorrodedMetal", "H": "Sandstone", "V": "CrackedLava", "A": "Fabric", "O": "Limestone",
    "E": "Glacier", "Q": "Pebble", "Z": "Salt", "K": "Snow", "T": "SmoothPlastic",
}
ROLES = ("tranchant", "metal", "orne", "gemme", "lueur", "cuir", "bois")
ROLES_CLES = ("tranchant", "metal", "orne", "gemme", "lueur")  # grandes surfaces ou lumineuses
ECART_CLE = 26.0  # écart minimal (ΔE Lab) entre deux skins, rôles clés
ECART_LUMINEUX = 34.0  # gemme et lueur : la teinte de rareté en efface une part (voir RARETES)
ECART_SECONDAIRE = 14.0  # idem pour le cuir et le bois, naturellement sombres


def hexa(texte):
    return tuple(int(texte[i:i + 2], 16) for i in (0, 2, 4))


def T(tr, me, orn, ge, lu, cu, bo):
    """Un thème : chaque rôle = « RRGGBB matière reflet% »."""
    jeu = {}
    for role, valeur in zip(ROLES, (tr, me, orn, ge, lu, cu, bo)):
        couleur, matiere, reflet = valeur.split()
        jeu[role] = (hexa(couleur), matiere, int(reflet))
    return jeu


# (nom du skin, rôles). Les matières à relief (Slate, Granite, Ice...) donnent un grain sans image envoyée.
THEMES = {
    "braise": ("Braise", T("5C3026 C 0", "463A38 M 0", "B2562A M 10", "FF8232 N 0", "FFA03C N 0", "42221A L 0", "54301F W 0")),
    "sang": ("Sang", T("8A1824 M 20", "4A282C M 0", "B02834 M 15", "E6283C N 0", "FF505A N 0", "3A161A L 0", "582828 W 0")),
    "givre": ("Givre", T("B0E2F8 I 0", "82AAC8 E 0", "D6F0FF I 0", "96E1FF N 0", "C8F5FF N 0", "788CA0 L 0", "BECDD7 W 0")),
    "aube": ("Aube", T("FFEEBE F 25", "D6B25C M 20", "FFD76E M 30", "FFF4C8 N 0", "FFECA0 N 0", "C8B08C L 0", "DEC496 W 0")),
    "or": ("Or", T("F0C85A F 30", "C89632 M 25", "FFD65A M 35", "FFB43C G 0", "FFC864 N 0", "6E4620 L 0", "8C5A2A W 0")),
    "ombre": ("Ombre", T("3A2C54 S 0", "28203A M 0", "603C96 M 10", "AA5AFF N 0", "BE78FF N 0", "1E1626 L 0", "2C2034 W 0")),
    "obsidienne": ("Obsidienne", T("1C1A24 M 45", "12101A M 30", "3C285A M 20", "783CC8 G 30", "965AE6 N 0", "18141A L 0", "221E22 W 0")),
    "sylve": ("Sylve", T("608C54 M 5", "465C3C M 0", "96C45A M 0", "8CE664 N 0", "AAF078 N 0", "5A462C L 0", "608040 W 0")),
    "venin": ("Venin", T("5A8232 M 10", "3C4C28 M 0", "82BE32 F 10", "96FF50 N 0", "BEFF6E N 0", "3C3822 L 0", "505A32 W 0")),
    "orage": ("Orage", T("96AAD2 D 10", "505C82 M 0", "6EAAFF M 20", "FFF06E N 0", "78C8FF N 0", "3C425C L 0", "5A6482 W 0")),
    "acier": ("Acier", T("ACB4C0 M 15", "606874 M 10", "8C96A4 D 0", "BECDE6 G 0", "C8DCFF N 0", "463C38 L 0", "605448 W 0")),
    "argent": ("Argent", T("EEF0F8 F 30", "C8CCD6 M 30", "E1E6F0 F 25", "D2E1FF G 20", "EBF5FF N 0", "6E6E78 L 0", "969696 W 0")),
    "bronze": ("Bronze", T("BE7E46 M 15", "825430 M 10", "D69650 M 20", "F0AA3C G 0", "FFBE64 N 0", "563422 L 0", "704C30 W 0")),
    "pierre": ("Pierre", T("96907E R 0", "64605A S 0", "AAA08C H 0", "C8AA6E G 0", "E6C882 N 0", "50463C L 0", "786858 W 0")),
    "os": ("Os", T("E4DCC4 P 5", "AAA08C H 0", "CDBEA0 P 5", "C8E678 N 0", "DCF08C N 0", "46342A L 0", "C8BEA0 W 0")),
    "brume": ("Brume", T("BECED0 M 10", "8C9CA0 M 0", "AAC4C8 P 0", "DCF0F0 G 0", "E1F5F5 N 0", "647074 L 0", "96A0A0 W 0")),
    "lune": ("Lune", T("CDDCFF F 20", "6E7CAA M 0", "AAB9EB M 15", "DCE6FF N 0", "EBF0FF N 0", "3C4264 L 0", "646E96 W 0")),
    "cendre": ("Cendre", T("766E6A S 0", "544E4A M 0", "966E5A M 0", "E68C50 N 0", "FFAA64 N 0", "3C322C L 0", "605650 W 0")),
    "magma": ("Magma", T("2E2220 B 0", "1E1816 M 0", "FF781E V 0", "FFA028 N 0", "FFC850 N 0", "2A1A16 L 0", "3A2A24 W 0")),
    "verre": ("Verre", T("C8EBEE G 25", "96BEC8 G 10", "B4DCE6 G 15", "E6FAFF N 0", "F0FFFF N 0", "6E8C96 L 0", "A0B8BE W 0")),
    "azur": ("Azur", T("3C82DC M 20", "28508C M 0", "5AAAF5 M 20", "64C8FF N 0", "96E1FF N 0", "28365A L 0", "3C5078 W 0")),
    "sel": ("Sel", T("EEE8E4 Z 0", "B4AAA6 M 0", "DCCEC8 Z 0", "FFB4A0 G 0", "FFD2C4 N 0", "6E5A52 L 0", "B0A096 W 0")),
}

# Thème du nom, arme par arme (ordre 01..26). Relu un par un : chaque ligne dit ce que le nom évoque.
THEME_PAR_ARME = {
    "EPE": "brume os sel aube acier ombre os or obsidienne or cendre braise obsidienne argent ombre pierre verre "
           "lune bronze acier azur acier aube bronze lune obsidienne",
    "HAC": "venin cendre sylve lune obsidienne sang lune braise sylve ombre givre orage pierre cendre orage acier "
           "bronze os brume ombre pierre os bronze sylve sang givre",
    "LAN": "obsidienne azur ombre acier orage cendre sylve azur aube acier os or bronze obsidienne givre pierre "
           "brume orage acier sang brume sang os sylve pierre argent",
    "DAG": "obsidienne ombre lune obsidienne argent verre ombre obsidienne acier or brume cendre argent lune sang "
           "azur venin venin sang acier bronze acier pierre brume cendre or",
    "ARC": "brume bronze sylve orage cendre lune sylve venin os verre sylve lune sylve obsidienne os bronze orage "
           "or obsidienne pierre sylve aube sylve bronze orage brume",
    "ARB": "acier cendre sang pierre acier orage verre acier orage pierre bronze bronze bronze os acier obsidienne "
           "orage acier acier os ombre pierre acier braise cendre givre",
    "BFE": "braise braise braise or cendre magma braise sang bronze or or lune sang cendre braise ombre venin "
           "bronze magma sang magma braise bronze or aube obsidienne",
    "BGI": "givre givre obsidienne azur givre brume argent verre acier lune pierre azur argent acier givre bronze "
           "or argent verre lune ombre os brume givre os azur",
    "BLU": "aube or or bronze argent or aube argent or os verre aube lune or bronze brume verre aube azur or aube "
           "braise bronze aube argent or",
    "BDA": "ombre brume obsidienne os os ombre obsidienne sang pierre braise sang cendre obsidienne os ombre magma "
           "obsidienne lune brume venin cendre braise os orage acier pierre",
    "MAS": "or azur pierre sylve os pierre aube cendre orage argent braise or ombre os bronze acier argent pierre "
           "orage pierre bronze cendre verre acier or brume",
    "FLE": "obsidienne acier cendre acier bronze sylve sylve sylve acier pierre orage bronze os acier venin or "
           "bronze cendre sang bronze obsidienne cendre cendre argent venin sylve",
}
CODES = {"EPE": "epees", "HAC": "haches", "LAN": "lances", "DAG": "dagues", "ARC": "arcs", "ARB": "arbaletes",
         "BFE": "batons_feu", "BGI": "batons_givre", "BLU": "batons_lumiere", "BDA": "batons_damnes",
         "MAS": "masses", "FLE": "fleaux"}
# Armes de départ (« <catégorie>_001 ») : un thème sobre par catégorie.
THEME_DEPART = {"epees": "argent", "haches": "bronze", "lances": "sylve", "dagues": "obsidienne",
                "arcs": "sylve", "arbaletes": "acier", "batons_feu": "braise", "batons_givre": "givre",
                "batons_lumiere": "aube", "batons_damnes": "ombre", "masses": "pierre", "fleaux": "cendre"}

# Couleurs des animations par catégorie : (coup normal M1 / critique, compétence de la classe de base).
# Sources : WeaponVfx.lua (attack_*, critical_*) et SkillVfx.lua (classes epeiste, hacheur, ...).
ANIMATION = {
    "epees": ((160, 205, 255), (200, 210, 225)), "haches": ((255, 196, 140), (190, 90, 60)),
    "lances": ((190, 225, 255), (150, 180, 120)), "dagues": ((150, 235, 200), (110, 60, 140)),
    "arcs": ((245, 225, 170), (120, 160, 70)), "arbaletes": ((200, 205, 215), (140, 110, 80)),
    "masses": ((235, 205, 165), (160, 160, 170)), "fleaux": ((205, 165, 255), (170, 70, 70)),
    "batons_feu": ((255, 125, 45), (255, 110, 30)), "batons_givre": ((150, 222, 255), (130, 200, 255)),
    "batons_lumiere": ((255, 230, 150), (255, 230, 150)), "batons_damnes": ((165, 65, 225), (90, 30, 110)),
}

# Paliers de rareté : teinte mélangée aux rôles lumineux, reflet minimal, rôles passés en Neon. Commun : rien.
# `nu` : part de teinte de l'ornement quand l'arme n'a ni gemme ni lueur (19 armes).
RARETES = {
    "commun": {"teinte": (0, 0, 0), "mel": {}, "nu": 0, "reflet": {}, "neon": []},
    "rare": {"teinte": (90, 160, 255), "mel": {"gemme": 0.18, "lueur": 0.18, "orne": 0.08}, "nu": 0.20,
             "reflet": {"tranchant": 10, "orne": 10}, "neon": []},
    "epique": {"teinte": (190, 110, 255), "mel": {"gemme": 0.30, "lueur": 0.30, "orne": 0.16}, "nu": 0.32,
               "reflet": {"tranchant": 20, "orne": 25}, "neon": ["gemme"]},
    "legendaire": {"teinte": (255, 176, 60), "mel": {"gemme": 0.42, "lueur": 0.42, "orne": 0.28, "tranchant": 0.06},
                   "nu": 0.45, "reflet": {"tranchant": 35, "orne": 40}, "neon": ["gemme", "lueur"]},
}


# ---------------------------------------------------------------------------------------------- couleur
def melange(a, b, t):
    return tuple(int(round(a[i] + (b[i] - a[i]) * t)) for i in range(3))


def _lin(c):
    c /= 255
    return c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4


def _gam(c):
    c = 12.92 * c if c <= 0.0031308 else 1.055 * c ** (1 / 2.4) - 0.055
    return max(0, min(255, int(round(c * 255))))


def vers_lab(rgb):
    r, g, b = (_lin(c) for c in rgb)
    x = (0.4124 * r + 0.3576 * g + 0.1805 * b) / 0.95047
    y = 0.2126 * r + 0.7152 * g + 0.0722 * b
    z = (0.0193 * r + 0.1192 * g + 0.9505 * b) / 1.08883

    def f(t):
        return t ** (1 / 3) if t > 0.008856 else 7.787 * t + 16 / 116

    fx, fy, fz = f(x), f(y), f(z)
    return 116 * fy - 16, 500 * (fx - fy), 200 * (fy - fz)


def depuis_lab(L, a, b):
    fy = (L + 16) / 116
    fx, fz = fy + a / 500, fy - b / 200

    def g(t):
        return t ** 3 if t ** 3 > 0.008856 else (t - 16 / 116) / 7.787

    x, y, z = g(fx) * 0.95047, g(fy), g(fz) * 1.08883
    r = 3.2406 * x - 1.5372 * y - 0.4986 * z
    gg = -0.9689 * x + 1.8758 * y + 0.0415 * z
    bb = 0.0557 * x - 0.2040 * y + 1.0570 * z
    return _gam(max(0, r)), _gam(max(0, gg)), _gam(max(0, bb))


def ecart(a, b):
    return math.dist(vers_lab(a), vers_lab(b))


# Fenêtres de recherche par rôle : (luminosité en moins, en plus, rotation de teinte en °, chroma minimale relative).
# Un rôle lumineux reste clair et saturé ; le cuir et le bois ne passent pas au blanc.
FENETRES = {
    "gemme": (15, 35, 150, 0.7), "lueur": (15, 35, 150, 0.7),
    "tranchant": (35, 35, 75, 0.0), "metal": (40, 40, 75, 0.0), "orne": (40, 40, 75, 0.0),
    "cuir": (25, 35, 75, 0.0), "bois": (25, 35, 75, 0.0),
}


# Gemme et lueur sont en Neon : la matière tire toutes les couleurs claires vers le jaune ou le blanc, et deux
# skins aux teintes voisines (orange et jaune) deviennent indiscernables malgré un écart ΔE correct. On exige
# donc en plus un écart de teinte (degrés) avec chaque autre skin quand les deux couleurs sont saturées.
ROLES_LUMINEUX = ("gemme", "lueur")
ECART_TEINTE = 38.0
CHROMA_TEINTE = 18.0  # en dessous, la couleur est presque grise : la teinte ne veut rien dire


def teinte_ecartee(lab, autres):
    chroma = math.hypot(lab[1], lab[2])
    if chroma < CHROMA_TEINTE:
        return True
    angle = math.degrees(math.atan2(lab[2], lab[1]))
    for o in autres:
        if math.hypot(o[1], o[2]) < CHROMA_TEINTE:
            continue
        d = abs(angle - math.degrees(math.atan2(o[2], o[1]))) % 360
        if min(d, 360 - d) < ECART_TEINTE:
            return False
    return True


def viable(lab):
    """Une flamme ou un orbe viable survit au Neon : assez saturé, pas trop clair (gris acceptés)."""
    chroma = math.hypot(lab[1], lab[2])
    return lab[0] <= LUMINEUX_MAX + 0.5 and (chroma >= CHROMA_LUMINEUX * 0.95 or chroma < 3)


def separer(couleur, autres, minimum, rendu=lambda c: c, role="orne", rotation=None):
    """Écarte `couleur` de toutes les `autres` d'au moins `minimum` (ΔE Lab) en la déplaçant le moins possible.

    `rendu` donne la couleur vue en jeu ; `autres` sont déjà des couleurs vues. Cherche, dans la fenêtre
    du rôle (FENETRES), la variante de luminosité, de teinte et de chroma la plus proche de l'original qui
    respecte l'écart ; à défaut, celle qui s'en approche le plus."""
    if all(ecart(rendu(couleur), o) >= minimum for o in autres) and (
        role not in ROLES_LUMINEUX
        or (teinte_ecartee(vers_lab(rendu(couleur)), [vers_lab(o) for o in autres]) and viable(vers_lab(couleur)))
    ):
        return couleur
    moins, plus, tourne, chroma_min = FENETRES[role]
    if rotation is not None:
        tourne = min(tourne, rotation)
    L0, a0, b0 = vers_lab(couleur)
    chroma0, teinte0 = math.hypot(a0, b0), math.atan2(b0, a0)
    labs = [vers_lab(o) for o in autres]
    meilleur, meilleur_cout, repli, repli_ecart = None, 1e9, couleur, -1.0
    for dL in range(-moins, plus + 1, 3):
        for dh in range(-tourne, tourne + 1, 10):
            for facteur in (0.6, 0.85, 1.0, 1.25, 1.6, 2.2, 3.0):
                if facteur < chroma_min:
                    continue
                chroma = chroma0 * facteur if chroma0 > 12 else 20 * facteur
                angle = teinte0 + math.radians(dh)
                candidat = depuis_lab(L0 + dL, chroma * math.cos(angle), chroma * math.sin(angle))
                lab_c = vers_lab(rendu(candidat))
                pire = min(math.dist(lab_c, lo) for lo in labs)
                if role in ROLES_LUMINEUX and not teinte_ecartee(lab_c, labs):
                    pire = min(pire, minimum - 1)  # même famille de couleur qu'un autre skin : refusé
                if role in ROLES_LUMINEUX and not viable(vers_lab(candidat)):
                    pire = min(pire, minimum - 2)  # délavé par le Neon : refusé
                cout = math.dist(vers_lab(candidat), (L0, a0, b0))
                if pire >= minimum and cout < meilleur_cout:
                    meilleur, meilleur_cout = candidat, cout
                if pire > repli_ecart:
                    repli, repli_ecart = candidat, pire
    return meilleur if meilleur is not None else repli


# ---------------------------------------------------------------------------------------------- skins
def role_de(maillage):
    return maillage.rsplit("_", 1)[-1]


def skin_origine(donnees):
    matiere = {"cuir": "L", "bois": "W", "metal": "M", "tranchant": "M", "orne": "M", "gemme": "G", "lueur": "N"}
    reflet = {"tranchant": 8, "metal": 4}
    return {role_de(m): (tuple(i["rgb"]), matiere[role_de(m)], reflet.get(role_de(m), 0))
            for m, i in donnees["meshes"].items()}


def skin_theme(theme, roles):
    return {r: THEMES[theme][1][r] for r in roles}


def skin_animation(categorie, roles):
    m1, sk = ANIMATION[categorie]
    blanc = (245, 245, 250)
    jeu = {
        "tranchant": (melange(m1, blanc, 0.35), "F", 22),
        "metal": (melange((70, 74, 84), m1, 0.45), "M", 18),
        "orne": (melange(m1, (30, 30, 40), 0.15), "D", 18),
        "gemme": (melange(sk, blanc, 0.25), "N", 0),
        "lueur": (melange(m1, blanc, 0.45), "N", 0),
        "cuir": (melange(sk, (20, 18, 24), 0.45), "A", 0),
        "bois": (melange(sk, (40, 30, 22), 0.55), "W", 0),
    }
    return {r: jeu[r] for r in roles}


def part_rarete(roles, role, rarete):
    """Part de teinte de rareté mélangée à ce rôle (même règle que WeaponSkin.look côté Lua)."""
    p = RARETES[rarete]
    if role == "orne" and "gemme" not in roles and "lueur" not in roles:
        return p["nu"]
    return p["mel"].get(role, 0)


def seuil(role):
    if role in ("gemme", "lueur"):
        return ECART_LUMINEUX
    return ECART_CLE if role in ROLES_CLES else ECART_SECONDAIRE


def espacer(s1, s2, s3):
    """Éloigne s3 (Animation, ancré sur la couleur des effets) de s1, puis s2 (Thème) de s1 et s3.

    Les données ne dépendent pas de la rareté : l'objet tenu peut en avoir une autre que celle du catalogue.
    Le thème tourne moins en teinte (60°) pour rester lisible dans son nom."""
    for role in list(s3):
        c, m, r = s3[role]
        s3[role] = (separer(c, [s1[role][0]], seuil(role), role=role), m, r)
    for role in list(s2):
        c, m, r = s2[role]
        s2[role] = (separer(c, [s1[role][0], s3[role][0]], seuil(role), role=role, rotation=None if role in ROLES_LUMINEUX else 60), m, r)


CHROMA_LUMINEUX = 42.0  # chroma Lab minimal d'une flamme ou d'un orbe : en dessous, le Neon la rend crème
LUMINEUX_MAX = 80.0  # clarté Lab maximale : le Neon ajoute de la lumière, au-delà tout devient blanc


def vivifier(rgb):
    """Rend une couleur de gemme ou de lueur assez saturée et pas trop claire pour survivre au Neon."""
    L, a, b = vers_lab(rgb)
    chroma = math.hypot(a, b)
    if chroma < 3:  # gris : aucune teinte à sauver
        return rgb
    facteur = max(1.0, CHROMA_LUMINEUX / chroma)
    r, g, bl = depuis_lab(min(L, LUMINEUX_MAX), a * facteur, b * facteur)
    return tuple(max(0, min(255, round(v))) for v in (r, g, bl))


def theme_de(cle, categorie):
    if cle.endswith("_001"):
        return THEME_DEPART[categorie]
    code, numero = cle.split("-")
    return THEME_PAR_ARME[code].split()[int(numero) - 1]


def construire():
    skins = {}
    for cle, d in ARMES.items():
        s1 = skin_origine(d)
        theme = theme_de(cle, d["categorie"])
        s2 = skin_theme(theme, s1)
        s3 = skin_animation(d["categorie"], s1)
        for jeu in (s1, s2, s3):  # flammes et orbes : saturés et pas trop clairs, avant de chercher l'écart
            for role in ROLES_LUMINEUX:
                if role in jeu:
                    c, m, r = jeu[role]
                    jeu[role] = (vivifier(c), m, r)
        espacer(s1, s2, s3)
        skins[cle] = [("Origine", s1), (THEMES[theme][0], s2), ("Animation", s3)]
    return skins


def avec_rarete(roles, rarete):
    """Même calcul que WeaponSkin.look côté Lua : sert au rapport de distinction."""
    p = RARETES[rarete]
    sortie = {}
    for role, (c, m, r) in roles.items():
        part = part_rarete(roles, role, rarete)
        if part > 0:
            c = melange(c, p["teinte"], part)
        r = max(r, p["reflet"].get(role, 0))
        sortie[role] = (c, "N" if role in p["neon"] else m, r)
    return sortie


# ---------------------------------------------------------------------------------------------- fichier
def chaine(nom, roles):
    morceaux = [nom]
    for role in ROLES:
        if role in roles:
            (r, g, b), m, refl = roles[role]
            morceaux.append(f"{role}:{r:02X}{g:02X}{b:02X}:{m}:{refl}")
    return ";".join(morceaux)


def lua_valeur(v):
    if isinstance(v, dict):
        return "{" + ", ".join(f"{k} = {lua_valeur(x)}" for k, x in v.items()) + "}"
    if isinstance(v, (list, tuple)):
        return "{" + ", ".join(lua_valeur(x) for x in v) + "}"
    if isinstance(v, str):
        return json.dumps(v, ensure_ascii=False)
    return repr(v)


def ecrire(skins):
    lignes = [
        "--!strict",
        "-- GENERE par tools/gen_weapon_skins.py : ne pas modifier à la main.",
        "-- 3 skins par arme : Origine (palette Blender), Thème du nom, Animation (couleur des effets M1 et compétences).",
        "-- Un skin = « nom;rôle:RRGGBB:matière:reflet% ;... » (matière : code de `materials`).",
        "-- Clé = nom du modèle dans ReplicatedStorage.WeaponVisuals (« EPE-04 », « epees_001 »).",
        "",
        "local WeaponSkins = {}",
        "",
        "local materials: { [string]: string } = " + lua_valeur(MATIERES),
        "",
        "-- Teinte, parts de teinte, reflets (%) et rôles passés en Neon, selon la rareté de l'objet tenu.",
        "type Tier = {",
        "\tteinte: { number },",
        "\tmel: { [string]: number },",
        "\tnu: number,",
        "\treflet: { [string]: number },",
        "\tneon: { string },",
        "}",
        "local rarity: { [string]: Tier } = "
        + lua_valeur({k: {**v, "teinte": list(v["teinte"])} for k, v in RARETES.items()}),
        "",
        "local skins: { [string]: { string } } = {",
    ]
    for cle, trois in skins.items():
        lignes.append(f'\t["{cle}"] = {{')
        for nom, roles in trois:
            lignes.append(f'\t\t"{chaine(nom, roles)}",')
        lignes.append("\t},")
    lignes += ["}", "", "WeaponSkins.materials = materials", "WeaponSkins.rarity = rarity", "WeaponSkins.skins = skins", "", "return WeaponSkins", ""]
    SORTIE.write_text("\n".join(lignes), encoding="utf-8", newline="\n")


def formater():
    stylua = shutil.which("stylua")
    if stylua is None:
        print("stylua introuvable : fichier non mis en forme", file=sys.stderr)
        return
    subprocess.run([stylua, str(SORTIE)], check=True)
    verif = subprocess.run([stylua, "--check", str(SORTIE)], capture_output=True, text=True)
    print("stylua --check :", "conforme" if verif.returncode == 0 else "ECHEC\n" + verif.stdout[:400])


# ---------------------------------------------------------------------------------------------- audit
def audit(skins):
    print("Rapport de distinction (ΔE Lab, après rareté de l'arme)")
    paires = ((0, 1), (0, 2), (1, 2))
    moyennes = {p: [] for p in paires}
    trop_proches = []
    for cle, trois in skins.items():
        rarete = ARMES[cle]["rarete"]
        jeux = [avec_rarete(roles, rarete) for _, roles in trois]
        for i, j in paires:
            ecarts = {r: ecart(jeux[i][r][0], jeux[j][r][0]) for r in jeux[i]}
            moyennes[(i, j)].append((sum(ecarts.values()) / len(ecarts), cle))
            for r, e in ecarts.items():
                if e < seuil(r) * 0.6:  # la rareté peut en effacer une part : tolérance de 40 %
                    trop_proches.append((cle, r, i + 1, j + 1, round(e, 1)))
    for (i, j), liste in moyennes.items():
        liste.sort()
        valeurs = [v for v, _ in liste]
        print(f"  skins {i + 1}/{j + 1} : moyenne par arme min {valeurs[0]:.1f} ({liste[0][1]}), "
              f"médiane {valeurs[len(valeurs) // 2]:.1f}, <30 : {sum(1 for v in valeurs if v < 30)}")
    print(f"  rôles sous le seuil ({ECART_CLE} clés, {ECART_SECONDAIRE} cuir/bois) : {len(trop_proches)} sur {sum(len(t[0][1]) for t in skins.values()) * 3}")
    for ligne in trop_proches[:25]:
        print("   ", ligne)
    compte = {}
    for trois in skins.values():
        compte[trois[1][0]] = compte.get(trois[1][0], 0) + 1
    print("  thèmes :", dict(sorted(compte.items(), key=lambda kv: -kv[1])))


def verifier_table():
    manquants = []
    for code, cat in CODES.items():
        attendus = {f"{code}-{i:02d}" for i in range(1, 27)}
        manquants += sorted(attendus - set(ARMES))
        nb = len(THEME_PAR_ARME[code].split())
        assert nb == 26, f"{code} : {nb} thèmes au lieu de 26"
        for t in THEME_PAR_ARME[code].split():
            assert t in THEMES, f"thème inconnu : {t} ({code})"
        assert {ARMES[f"{code}-01"]["categorie"]} == {cat}
    assert not manquants, manquants
    assert len(ARMES) == 324


if __name__ == "__main__":
    sys.stdout.reconfigure(encoding="utf-8")
    verifier_table()
    resultat = construire()
    ecrire(resultat)
    formater()
    print(len(resultat), "armes")
    if "--audit" in sys.argv:
        audit(resultat)
