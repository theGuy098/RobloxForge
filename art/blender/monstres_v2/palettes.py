"""Palettes des monstres v2 : par région, 3 tons plus un accent (docs/direction_artistique.md, docs/bible_monde.md §teintes).

Règle : l'accent est la SEULE couleur vive d'une région ; il ne sert qu'à signaler la magie ou le danger (yeux, fissures,
cristaux actifs, lueurs). Les « matières communes » (ivoire, sombre, cuir, bois, corde, fer) ne comptent pas comme tons : ce sont des
neutres de matière, identiques partout, jamais saturés.
"""

# matières communes (valeur >= 0,2 : jamais de noir pur, contrat §5)
IVOIRE = (226, 216, 190)
SOMBRE = (62, 52, 52)
CUIR = (108, 78, 54)
BOIS = (98, 72, 50)
CORDE = (176, 148, 100)
FER = (128, 130, 136)
ROSE_CHAIR = (196, 140, 128)

PALETTES = {
    # côte : ardoise des toits du port, sable de plage, brique rouillée ; l'accent est la lueur d'écume (magie des noyés)
    "rives": {"tons": [(82, 104, 116), (196, 176, 134), (150, 86, 64)], "accent": (104, 190, 172)},
    # champs de sel : sel clair, terre brune, vert-gris de prairie ; accent ambre (feu des braises, fissures actives)
    "champs_de_sel": {"tons": [(214, 202, 174), (112, 86, 60), (120, 130, 100)], "accent": (236, 164, 60)},
    # régions suivantes : teintes dominantes de la bible (vert-gris, brun-vert, gris froid, ocre, blanc bleuté, noir-rouge, pierre claire)
    "sylve_grise": {"tons": [(112, 126, 106), (84, 92, 78), (150, 140, 120)], "accent": (170, 210, 120)},
    "brume_noire": {"tons": [(96, 92, 66), (62, 70, 58), (130, 120, 92)], "accent": (150, 214, 150)},
    "col_noir": {"tons": [(112, 116, 126), (78, 80, 90), (150, 144, 138)], "accent": (226, 140, 70)},
    "sablerune": {"tons": [(200, 164, 106), (150, 110, 70), (226, 204, 160)], "accent": (110, 200, 210)},
    "couronne_blanche": {"tons": [(214, 222, 232), (150, 170, 196), (110, 124, 148)], "accent": (130, 214, 240)},
    "cendres_vives": {"tons": [(70, 58, 56), (120, 62, 50), (96, 84, 80)], "accent": (255, 122, 44)},
    "antique_couronne": {"tons": [(196, 190, 172), (150, 144, 128), (110, 104, 96)], "accent": (222, 188, 96)},
}


def palette(region):
    p = PALETTES[region]
    return p["tons"], p["accent"]
