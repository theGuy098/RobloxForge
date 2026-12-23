"""Robes de la faune (source unique, Python pur : lue par le generateur Blender et par tools/gen/gen_wildlife.py).

Trois tons naturels par espece : corps, ventre (dessous, museau, collier), accent (marque ou 3e ton).
Roles supplementaires facultatifs : sombre (nez, sabots, yeux), corne (bois, cornes, bec), pied, rouge.
"""

SOMBRE = (52, 40, 36)
CORNE = (226, 214, 188)

ROBES = {
    "lapin": {"corps": (150, 128, 106), "ventre": (236, 228, 216), "accent": (232, 160, 168)},
    "lievre": {"corps": (176, 134, 84), "ventre": (238, 224, 200), "accent": (224, 150, 100), "sombre": (40, 32, 30)},
    "cerf": {"corps": (150, 96, 58), "ventre": (214, 190, 158), "accent": (96, 62, 40), "corne": (222, 204, 170)},
    "biche": {"corps": (176, 124, 82), "ventre": (232, 214, 186), "accent": (120, 84, 56)},
    "sanglier": {"corps": (92, 74, 62), "ventre": (126, 100, 80), "accent": (52, 42, 38), "corne": (236, 226, 200)},
    "renard": {"corps": (206, 104, 44), "ventre": (246, 238, 226), "accent": (60, 46, 40)},
    "mouton": {"corps": (238, 232, 218), "ventre": (214, 204, 186), "accent": (160, 128, 98), "corne": (176, 150, 112)},
    "aurochs": {"corps": (84, 66, 56), "ventre": (150, 124, 100), "accent": (214, 196, 168), "corne": (236, 226, 200)},
    "ecureuil": {"corps": (196, 100, 50), "ventre": (246, 236, 218), "accent": (140, 70, 38)},
    "canard": {"corps": (150, 128, 108), "ventre": (214, 208, 198), "accent": (40, 120, 84), "corne": (236, 188, 56),
               "pied": (226, 132, 48)},
    "faisan": {"corps": (170, 92, 44), "ventre": (246, 240, 228), "accent": (36, 96, 86), "corne": (214, 200, 160),
               "pied": (150, 140, 120), "rouge": (196, 52, 48), "queue": (160, 118, 66)},
    "mouette": {"corps": (244, 246, 248), "ventre": (226, 232, 238), "accent": (148, 164, 186), "corne": (236, 120, 64),
                "pied": (214, 76, 60)},
    # ---- suite : lots 3 a 7
    "chevre": {"corps": (206, 196, 178), "ventre": (236, 230, 216), "accent": (122, 96, 70), "corne": (150, 126, 96)},
    "mouflon": {"corps": (150, 100, 66), "ventre": (232, 220, 196), "accent": (96, 66, 48), "corne": (186, 160, 118)},
    "bouquetin": {"corps": (150, 126, 96), "ventre": (216, 200, 170), "accent": (90, 72, 56), "corne": (170, 146, 108)},
    "daim": {"corps": (176, 124, 72), "ventre": (236, 222, 196), "accent": (96, 66, 44), "corne": (206, 184, 140)},
    "elan": {"corps": (92, 70, 56), "ventre": (190, 166, 136), "accent": (70, 52, 42), "corne": (206, 184, 140)},
    "bison": {"corps": (96, 66, 48), "ventre": (126, 90, 66), "accent": (60, 42, 34), "corne": (60, 52, 46)},
    "cheval": {"corps": (150, 96, 62), "ventre": (186, 132, 92), "accent": (56, 40, 34)},
    "loup": {"corps": (140, 140, 142), "ventre": (216, 212, 204), "accent": (84, 82, 86)},
    "ours": {"corps": (104, 70, 48), "ventre": (150, 108, 76), "accent": (62, 44, 34), "sombre": (56, 44, 38)},
    "blaireau": {"corps": (128, 128, 136), "ventre": (236, 236, 238), "accent": (176, 176, 184), "sombre": (58, 56, 62)},
    "lynx": {"corps": (186, 150, 104), "ventre": (236, 224, 204), "accent": (96, 80, 66), "sombre": (56, 46, 40)},
    "puma": {"corps": (192, 150, 98), "ventre": (232, 214, 184), "accent": (84, 62, 46)},
    "perdrix": {"corps": (150, 126, 94), "ventre": (196, 176, 146), "accent": (150, 84, 56), "corne": (190, 130, 90),
                "pied": (190, 130, 90), "rouge": (204, 110, 66)},
    "oie": {"corps": (146, 128, 108), "ventre": (204, 194, 180), "accent": (238, 236, 230), "corne": (238, 150, 60),
            "pied": (238, 150, 60)},
    "dinde": {"corps": (112, 80, 54), "ventre": (92, 68, 50), "accent": (118, 150, 176), "queue": (168, 126, 74),
              "rouge": (200, 60, 56), "corne": (190, 170, 130), "pied": (196, 128, 118)},
    "pigeon": {"corps": (128, 134, 148), "ventre": (150, 156, 168), "accent": (92, 146, 124), "sombre": (62, 62, 76),
               "corne": (220, 200, 190), "pied": (200, 96, 100)},
    "corbeau": {"corps": (66, 66, 84), "ventre": (60, 60, 76), "accent": (88, 96, 136), "sombre": (54, 54, 68),
                "corne": (70, 70, 80), "pied": (70, 66, 74)},
    "hibou": {"corps": (166, 126, 82), "ventre": (216, 192, 152), "accent": (98, 72, 50), "sombre": (56, 44, 38),
              "corne": (84, 70, 60), "pied": (206, 176, 120)},
    "buse": {"corps": (118, 86, 62), "ventre": (228, 214, 194), "accent": (94, 68, 52), "sombre": (58, 46, 40),
             "corne": (232, 190, 60), "pied": (232, 190, 60)},
    "faucon": {"corps": (98, 118, 146), "ventre": (232, 224, 210), "accent": (64, 70, 84), "sombre": (56, 54, 62),
               "corne": (232, 190, 60), "pied": (232, 190, 60)},
    "aigle": {"corps": (106, 78, 52), "ventre": (132, 98, 66), "accent": (200, 154, 84), "sombre": (62, 48, 40),
              "corne": (236, 196, 70), "pied": (236, 196, 70)},
    "vautour": {"corps": (88, 68, 54), "ventre": (112, 90, 68), "accent": (196, 150, 132), "sombre": (58, 46, 40),
                "corne": (176, 160, 130), "pied": (170, 150, 130)},
    "heron": {"corps": (132, 148, 166), "ventre": (226, 230, 234), "accent": (56, 62, 78), "sombre": (62, 62, 74),
              "corne": (232, 190, 70), "pied": (150, 134, 84)},
    "grue": {"corps": (150, 156, 164), "ventre": (214, 218, 222), "accent": (64, 68, 78), "sombre": (62, 62, 72),
             "rouge": (200, 56, 52), "corne": (206, 196, 140), "pied": (66, 62, 66)},
    "cigogne": {"corps": (242, 242, 240), "ventre": (250, 250, 248), "accent": (240, 238, 230), "sombre": (58, 58, 70),
                "corne": (212, 62, 52), "pied": (212, 72, 62)},
}


def palette(court):
    r = ROBES[court]
    base = {"sombre": SOMBRE, "corne": CORNE}
    base.update(r)
    return base
