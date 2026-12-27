"""71 · Sylvain ronceux : petit gardien d'écorce tressée, masque de bois à cornes, cœur de rose, fouet de ronce au bras gauche.
Mesures prises sur assets_src/monstres/bestiaire/sylvain_ronceux/reference.jpg (vue de face 105 px par stud, profil 152 px par stud)."""
import math
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from mathutils import Vector as V  # noqa: E402

from outils_marches_a import Peau, coque, cyl, elaguer, epine, feuille, grille, lame, orteils, planche, tube  # noqa: E402

ID = "sylvain_ronceux"
MORPHOTYPE = "BipedeBestial"
HAUTEUR = 5.5
TRIANGLES = 3400
RANG = "commun"
CENTRE = (0, 0)
ZONE_TETE = ((-0.95, -1.7, 3.0), (0.95, -0.3, 5.4))
ARTICULATIONS_EN_PLUS = {"Couronne": "Tete", "Coeur": "Poitrine", "Fouet1G": "CoudeG", "Fouet2G": "Fouet1G", "Fouet3G": "Fouet2G", "RoseG": "Fouet3G"}
MATIERES = {
    "sombre": {"hex": "#33241A", "matiere": "ecorce"},
    "ecorce_s": {"hex": "#694F39", "matiere": "ecorce"},
    "ecorce": {"hex": "#785A3C", "matiere": "ecorce"},
    "ecorce_c": {"hex": "#8E6D4B", "matiere": "bois"},
    "epine": {"hex": "#B79E7A", "matiere": "os"},
    "feuille": {"hex": "#5E8C3A", "matiere": "feuille"},
    "feuille_c": {"hex": "#86AE4A", "matiere": "feuille"},
    "liane": {"hex": "#4F7A32", "matiere": "champignon"},
    "liane_c": {"hex": "#6A9440", "matiere": "champignon"},
    "liane_s": {"hex": "#6B7038", "matiere": "champignon"},
    "rose": {"hex": "#C8385A", "matiere": "feuille"},
    "rose_c": {"hex": "#D4546E", "matiere": "feuille"},
    "lueur_rose": {"hex": "#D8405F", "matiere": "lueur"},
    "lueur_rose_c": {"hex": "#EE8A98", "matiere": "lueur"},
    "lueur_or": {"hex": "#F09A34", "matiere": "lueur"},
    "lueur_creme": {"hex": "#F4E7C5", "matiere": "lueur"},
}


MOUS = ("Fouet", "Rose")             # la liane molle ne compte pas comme appui


def _talons(g, d=None):
    """Les deux pieds basculent autour de leurs orteils plantés (degrés de talon levé)."""
    return {"@PiedG": orteils(-g), "@PiedD": orteils(-(g if d is None else d))}


G0, D0 = {"@PiedG": (0, 0, 0)}, {"@PiedD": (0, 0, 0)}
PIEDS = {**G0, **D0}


def _repos():
    """Respiration lourde ; le cœur bat deux fois par cycle ; la ronce se balance avec du retard."""
    c = [(0, {**PIEDS, "Bassin": (0, 0, 0), "Poitrine": (0, 0, 0), "Tete": (0, 0, 0), "EpauleG": (0, 0, 0), "EpauleD": (0, 0, 0), "CoudeG": (0, 0, 0), "CoudeD": (0, 0, 0),
              "Fouet1G": (0, 0, -3), "Fouet2G": (0, 0, 0), "Fouet3G": (0, 0, 3), "RoseG": (0, 0, 0), "Machoire": (0, 0, 0), "Coeur": (0, 0, 0)}),
         (0.9, {"Tete": (2, 7, 0), "Fouet2G": (3, 0, -5)}),
         (1.7, {**PIEDS, "Bassin": (-1, 0, 0.8, 0, -0.06, 0), "Poitrine": (4, -2, 0), "EpauleG": (4, 0, -4), "EpauleD": (5, 0, 4), "CoudeG": (5, 0, 0), "CoudeD": (7, 0, 0),
                "Fouet1G": (4, 0, 4), "Fouet3G": (0, 0, -6), "RoseG": (6, 0, -6), "Machoire": (-5, 0, 0)}),
         (2.5, {"Tete": (-1, -6, 0), "Fouet2G": (-3, 0, 5)}),
         (3.4, {**PIEDS, "Bassin": (0, 0, 0), "Poitrine": (0, 0, 0), "Tete": (0, 0, 0), "EpauleG": (0, 0, 0), "EpauleD": (0, 0, 0), "CoudeG": (0, 0, 0), "CoudeD": (0, 0, 0),
                "Fouet1G": (0, 0, -3), "Fouet2G": (0, 0, 0), "Fouet3G": (0, 0, 3), "RoseG": (0, 0, 0), "Machoire": (0, 0, 0), "Coeur": (0, 0, 0)})]
    for t in (0.35, 0.6, 2.05, 2.3):
        c += [(t - 0.12, {"Coeur": (0, 0, 0)}), (t, {"Coeur": (0, 0, 0, 0, 0, -0.07)}), (t + 0.12, {"Coeur": (0, 0, 0)})]
    return c


ANIMATIONS = {
    "repos": {"duree": 3.4, "boucle": True, "cles": _repos(), "suite": {"Couronne": ("Tete", 0.15, 0.5)}},
    # marche craquante : pas lourds, buste qui roule, chaque appui fait vibrer la tête
    "marche": {"duree": 1.2, "boucle": True, "pas": {"pieds": {"PiedG": 0.0, "PiedD": 0.5}, "foulee": 1.0, "appui": 0.62, "leve": 0.34, "cheville": 20},
               "suite": {"Couronne": ("Tete+Poitrine", 0.1, 0.6), "Fouet2G": ("Fouet1G", 0.1, 0.8), "Fouet3G": ("Fouet1G", 0.2, 1.0), "RoseG": ("Fouet1G", 0.28, 1.0)},
               "cles": [(0.0, {"Bassin": (-4, -8, 2, 0, -0.1, 0), "Poitrine": (-3, 12, -3), "Tete": (4, -5, 1), "EpauleG": (-20, 0, -6), "EpauleD": (24, 0, 6), "CoudeG": (4, 0, 0), "CoudeD": (22, 0, 0), "Fouet1G": (-10, 0, 4), "Machoire": (-3, 0, 0)}),
                        (0.1, {"Bassin": (-6, -7, 4, 0, -0.17, 0), "Tete": (-3, -5, 3), "Machoire": (-9, 0, 0)}, "sortie"),
                        (0.36, {"Bassin": (-3, 0, 5, 0, 0.0, 0), "Poitrine": (-1, 0, -5), "Tete": (3, 0, -1), "Machoire": (0, 0, 0)}),
                        (0.6, {"Bassin": (-4, 8, -2, 0, -0.1, 0), "Poitrine": (-3, -12, 3), "Tete": (4, 5, -1), "EpauleG": (22, 0, -6), "EpauleD": (-20, 0, 6), "CoudeG": (18, 0, 0), "CoudeD": (5, 0, 0), "Fouet1G": (12, 0, -4), "Machoire": (-3, 0, 0)}),
                        (0.7, {"Bassin": (-6, 7, -4, 0, -0.17, 0), "Tete": (-3, 5, -3), "Machoire": (-9, 0, 0)}, "sortie"),
                        (0.96, {"Bassin": (-3, 0, -5, 0, 0.0, 0), "Poitrine": (-1, 0, 5), "Tete": (3, 0, 1), "Machoire": (0, 0, 0)}),
                        (1.2, {"Bassin": (-4, -8, 2, 0, -0.1, 0), "Poitrine": (-3, 12, -3), "Tete": (4, -5, 1), "EpauleG": (-20, 0, -6), "EpauleD": (24, 0, 6), "CoudeG": (4, 0, 0), "CoudeD": (22, 0, 0), "Fouet1G": (-10, 0, 4), "Machoire": (-3, 0, 0)})]},
    # fouet de ronce : le bras part loin en arrière, le buste se détord, la ronce se déroule en dernier et balaie devant
    "attaque": {"duree": 1.6, "boucle": False, "reperes": {"prepare": 0.0, "impact": 0.78, "fin": 1.6}, "suite": {"Couronne": ("Tete+Poitrine", 0.08, 0.5)},
                "cles": [(0, {**PIEDS}),
                         (0.5, {**PIEDS, "Bassin": (2, 16, 3, 0.05, -0.18, 0.12), "Poitrine": (6, 30, 4), "Tete": (0, -34, 0), "EpauleG": (-38, 10, -62), "CoudeG": (34, 0, 0), "MainG": (10, 0, 0),
                                "EpauleD": (42, 0, 16), "CoudeD": (38, 0, 0), "Fouet1G": (-18, 0, 20), "Fouet2G": (-22, 0, 30), "Fouet3G": (-10, 0, 34), "RoseG": (0, 0, 20), "Machoire": (-4, 0, 0)}, "doux"),
                         (0.6, {"Bassin": (2, 18, 3, 0.05, -0.2, 0.14), "Poitrine": (7, 34, 4), "EpauleG": (-42, 10, -66), "Fouet1G": (-26, 0, 20), "Fouet2G": (-30, 0, 30), "Fouet3G": (-20, 0, 40)}, "entree"),
                         (0.78, {**PIEDS, "Bassin": (-8, -8, -3, -0.05, -0.3, -0.24), "Poitrine": (-10, -14, -5), "Tete": (6, 20, 0), "EpauleG": (62, 0, -20), "CoudeG": (10, 0, 0), "EpauleD": (-30, 0, 24), "CoudeD": (30, 0, 0),
                                 "Fouet1G": (-14, 0, -24), "Fouet2G": (-6, 0, 4), "Fouet3G": (0, 0, 40), "RoseG": (0, 0, 40), "Machoire": (-26, 0, 0)}, "sortie"),
                         (0.92, {"Bassin": (-9, -12, -4, -0.06, -0.32, -0.26), "Poitrine": (-10, -24, -6), "EpauleG": (66, 0, 34), "Fouet1G": (-6, 0, 30), "Fouet2G": (0, 0, 36), "Fouet3G": (0, 0, 84), "RoseG": (0, 0, 20), "Machoire": (-22, 0, 0)}, "doux"),
                         (1.2, {"Bassin": (-4, -5, -2, 0, -0.14, -0.08), "Poitrine": (-4, -12, -2), "Tete": (3, 12, 0), "EpauleG": (36, 0, 8), "EpauleD": (-8, 0, 10), "Fouet1G": (2, 0, 26), "Fouet2G": (4, 0, 24), "Fouet3G": (4, 0, 30), "Machoire": (-6, 0, 0)}, "doux"),
                         (1.6, {}, "doux")]},
    # enracinement défensif : le poing-nœud s'abat, le corps se tasse et tient, puis s'arrache du sol
    "speciale": {"duree": 2.6, "boucle": False, "reperes": {"prepare": 0.0, "impact": 0.84, "fin": 2.6}, "suite": {"Couronne": ("Tete+Poitrine", 0.08, 0.6)},
                 "cles": [(0, {**PIEDS, "@MainD": (0, 0, 0)}),
                          (0.3, {"@MainD": (0.25, 1.0, 0.35)}, "sortie"),
                          (0.6, {**PIEDS, "Bassin": (8, -14, 0, 0, 0.03, 0.12), "Poitrine": (14, -18, -4), "Tete": (4, 22, 0), "@MainD": (0.2, 2.5, 0.1, 90, 0, 0), "EpauleG": (-14, 0, -34), "CoudeG": (30, 0, 0), "Fouet1G": (0, 0, 14), "Fouet2G": (0, 0, 14), "Machoire": (-18, 0, 0)}, "doux"),
                          (0.7, {"Poitrine": (16, -20, -4), "@MainD": (0.2, 2.55, 0.15, 95, 0, 0)}, "entree"),
                          (0.84, {**PIEDS, "Bassin": (-14, 6, 0, 0, -0.66, 0.08), "Poitrine": (-32, 14, 4), "Tete": (34, -14, 0), "@MainD": (-0.35, -0.42, -1.0, -10, 0, 0), "EpauleG": (18, 0, -46), "CoudeG": (24, 0, 0), "Fouet1G": (30, 0, 24), "Fouet2G": (20, 0, 30), "Fouet3G": (10, 0, 30), "Machoire": (-28, 0, 0)}, "sortie"),
                          (0.95, {"Bassin": (-16, 6, 0, 0, -0.72, 0.08), "Tete": (28, -14, 0)}, "doux"),
                          (1.2, {"Bassin": (-14, 6, 0, 0, -0.68, 0.08), "Poitrine": (-30, 13, 4), "Tete": (32, -10, 0), "Fouet1G": (16, 0, 10), "Fouet2G": (10, 0, 12), "Fouet3G": (0, 0, 8), "Machoire": (-12, 0, 0)}, "doux"),
                          (1.9, {**PIEDS, "Bassin": (-15, 6, 0, 0, -0.7, 0.08), "Poitrine": (-32, 12, 3), "Tete": (30, 8, 0), "@MainD": (-0.35, -0.42, -1.0, -10, 0, 0), "EpauleG": (14, 0, -40), "CoudeG": (26, 0, 0), "Machoire": (-20, 0, 0)}, "doux"),
                          (2.25, {"Bassin": (-4, 2, 0, 0, -0.2, 0.05), "@MainD": (-0.1, 0.5, -0.5)}, "doux"),
                          (2.6, {}, "doux")]},
    "touche": {"duree": 0.6, "boucle": False, "suite": {"Couronne": ("Tete", 0.06, 0.9), "Fouet2G": ("Fouet1G", 0.06, 1.0), "Fouet3G": ("Fouet1G", 0.1, 1.2)},
               "cles": [(0, {**PIEDS}, "vif"),
                        (0.12, {**PIEDS, "Bassin": (8, -6, 0, 0, -0.12, 0.2), "Poitrine": (16, -14, 3), "Cou": (6, 0, 0), "Tete": (18, 10, -6), "EpauleG": (26, 0, -30), "EpauleD": (30, 0, 30), "CoudeG": (28, 0, 0), "CoudeD": (34, 0, 0), "Fouet1G": (24, 0, -16), "Machoire": (-24, 0, 0)}, "doux"),
                        (0.34, {"Bassin": (-4, 0, 0, 0, -0.1, 0.04), "Poitrine": (-6, -2, 0), "Tete": (-8, 2, 2), "EpauleG": (4, 0, -8), "EpauleD": (6, 0, 8), "Fouet1G": (-10, 0, 6)}, "doux"),
                        (0.6, {}, "doux")]},
    # mort : un sursaut, les genoux cèdent, il bascule autour de ses orteils plantés, le poing droit heurte le sol,
    # le coude lâche, le buste puis la tête s'écrasent, petit rebond, les jambes retombent
    "mort": {"duree": 2.2, "boucle": False, "suite": {"Couronne": ("Tete", 0.08, 0.7), "Fouet2G": ("Fouet1G", 0.08, 0.6), "Fouet3G": ("Fouet1G", 0.16, 0.6)},
             "cles": [(0, {**_talons(0), "@MainD": (0, 0, 0)}, "sortie"),
                      (0.2, {**_talons(0), "Bassin": (8, 0, 3, 0, -0.03, 0.2), "Poitrine": (12, 8, 3), "Tete": (16, -6, 5), "EpauleG": (16, 0, -40), "CoudeG": (24, 0, 0), "@MainD": (0.5, 0.75, -0.7, 50, 0, 0), "Machoire": (-30, 0, 0), "Fouet1G": (0, 0, -14)}, "doux"),
                      (0.48, {**_talons(14, 20), "Bassin": (-14, 4, -4, 0.05, -0.42, -0.35), "Poitrine": (-10, -4, -4), "Cou": (-4, 0, 0), "Tete": (-10, 4, -4), "EpauleG": (10, 0, -16), "CoudeG": (12, 0, 0), "@MainD": (0.15, 0.1, -1.2, 40, 0, 0), "Machoire": (-14, 0, 0), "Fouet1G": (0, 0, 8)}, "entree"),
                      (0.62, {**_talons(30, 40), "Bassin": (-26, 6, -6, 0.05, -0.74, -0.82), "Poitrine": (-14, -5, -5), "Cou": (6, 0, 0), "Tete": (4, 0, -2), "EpauleG": (16, 0, -44), "CoudeG": (16, 0, 0), "@MainD": (0.2, -0.3, -2.3, 20, 0, 0), "Fouet1G": (-6, 0, 0)}, "entree"),
                      (0.76, {**_talons(56, 62), "Bassin": (-48, 8, -4, 0.05, -0.62, -1.75), "Poitrine": (-10, -6, -4), "Cou": (16, 0, 0), "Tete": (18, -4, 0), "EpauleG": (10, 0, -72), "CoudeG": (10, 0, 0), "@MainD": (0.2, -0.55, -3.3, 0, 0, 0), "Machoire": (-26, 0, 0), "Fouet1G": (-10, 0, 30)}, "sortie"),
                      (0.86, {**_talons(66, 72), "Bassin": (-54, 7, 2, 0.05, -0.7, -2.1), "Poitrine": (-12, -6, 2), "Cou": (20, 0, 0), "Tete": (10, -4, 0), "@MainD": (0.2, -0.55, -3.3, 0, 0, 0), "Machoire": (-20, 0, 0)}, "entree"),
                      (1.08, {**_talons(118, 122), "Bassin": (-78, 0, 0, 0, -0.9, -2.85), "Poitrine": (0, 0, 0), "Cou": (34, 0, 0), "Tete": (50, 0, 4), "EpauleG": (-24, 0, -46), "CoudeG": (-4, 0, 0), "@MainD": (0.75, -0.53, -4.2, 0, 0, 0), "Machoire": (-26, 0, 0), "Fouet1G": (-20, 0, 0)}, "sortie"),
                      (1.2, {**_talons(126, 130), "Bassin": (-68, 0, 1, 0, -0.93, -2.9), "Tete": (50, 0, 2), "EpauleG": (-16, 0, -56), "@MainD": (0.8, -0.53, -4.2, 0, 0, 0), "Fouet1G": (-12, 0, 8)}, "entree"),
                      (1.34, {**_talons(134, 138), "Bassin": (-79, 0, 0, 0, -0.93, -2.95), "Tete": (56, 0, 5), "EpauleG": (-22, 0, -48), "@MainD": (0.8, -0.53, -4.2, 0, 0, 0), "Machoire": (-20, 0, 0), "Fouet1G": (-20, 0, 0)}, "doux"),
                      (1.95, {**_talons(138, 142), "Bassin": (-79, 0, 0, 0, -0.93, -2.95), "Cou": (32, 0, 0), "Tete": (52, 12, 14), "@MainD": (0.8, -0.53, -4.2, 0, 0, 0), "Machoire": (-8, 0, 0), "Fouet1G": (-20, 0, 4)}, "doux"),
                      (2.2, {**_talons(138, 142), "Bassin": (-79, 0, 0, 0, -0.93, -2.95), "Tete": (52, 12, 14), "@MainD": (0.8, -0.53, -4.2, 0, 0, 0), "Machoire": (-8, 0, 0)}, "doux")]},
}

VERT, LIME, ROSE_, BOIS, CREME = (94, 140, 58), (167, 201, 87), (200, 56, 90), (110, 82, 54), (244, 231, 197)
EFFETS = {
    "attack_sylvain_ronceux": {"layers": [
        {"kind": "trail", "anchor": "weapon", "joint": "RoseG", "offset": (0, 0, 0), "repere": "impact", "delay": 0, "texture": "leaf", "color": LIME, "color2": VERT, "size": 1.0, "duration": 0.35, "count": 14, "speed": 4},
        {"kind": "sweep", "anchor": "weapon", "joint": "Fouet3G", "offset": (0, 0, 0), "repere": "impact", "color": LIME, "color2": VERT, "size": 4.5, "duration": 0.3},
        {"kind": "burst", "anchor": "weapon", "joint": "RoseG", "offset": (0, 0.2, 0), "repere": "impact", "texture": "leaf", "color": ROSE_, "color2": CREME, "size": 0.4, "duration": 0.6, "count": 12, "speed": 6},
        {"kind": "burst", "anchor": "target", "joint": "RoseG", "offset": (0, 0, 0), "repere": "impact", "texture": "leaf", "color": VERT, "color2": LIME, "size": 0.5, "duration": 0.4, "count": 10, "speed": 7}]},
    "special_sylvain_ronceux": {"layers": [
        {"kind": "shockwave", "anchor": "ground", "joint": "MainD", "offset": (0, 0, 0), "repere": "impact", "texture": "smoke", "color": LIME, "color2": VERT, "size": 6, "duration": 0.55},
        {"kind": "burst", "anchor": "ground", "joint": "MainD", "offset": (0, 0.1, 0), "repere": "impact", "texture": "shard", "color": BOIS, "color2": (74, 53, 38), "size": 0.7, "duration": 0.8, "count": 14, "speed": 8},
        {"kind": "burst", "anchor": "ground", "joint": "MainD", "offset": (0, 0.1, 0), "repere": "impact", "texture": "smoke", "color": (160, 130, 96), "color2": BOIS, "size": 0.9, "duration": 0.6, "count": 8, "speed": 4},
        {"kind": "burst", "anchor": "ground", "joint": "MainD", "offset": (0, 0.2, 0), "repere": "impact", "texture": "leaf", "color": LIME, "color2": VERT, "size": 0.45, "duration": 1.0, "count": 16, "speed": 7},
        {"kind": "decal", "anchor": "ground", "joint": "Bassin", "offset": (0, 0, 0), "repere": "impact", "delay": 0.1, "texture": "rune", "color": VERT, "color2": LIME, "size": 5, "duration": 1.4}]},
    "death_sylvain_ronceux": {"layers": [
        {"kind": "burst", "anchor": "caster", "joint": "Coeur", "offset": (0, 0, -0.2), "delay": 0.2, "texture": "leaf", "color": ROSE_, "color2": CREME, "size": 0.4, "duration": 0.9, "count": 16, "speed": 4},
        {"kind": "burst", "anchor": "caster", "joint": "Couronne", "offset": (0, 0.3, 0), "delay": 1.1, "texture": "leaf", "color": LIME, "color2": VERT, "size": 0.45, "duration": 0.7, "count": 18, "speed": 3},
        {"kind": "burst", "anchor": "ground", "joint": "MainD", "offset": (0, 0.1, 0), "delay": 0.76, "texture": "smoke", "color": (160, 130, 96), "color2": BOIS, "size": 0.9, "duration": 0.5, "count": 8, "speed": 5},
        {"kind": "burst", "anchor": "ground", "joint": "Poitrine", "offset": (0, 0.1, 0), "delay": 1.07, "texture": "smoke", "color": (176, 146, 110), "color2": BOIS, "size": 1.6, "duration": 0.8, "count": 18, "speed": 9}]},
    "aura_sylvain_ronceux": {"layers": [
        {"kind": "aura", "anchor": "caster", "joint": "Coeur", "offset": (0, 0, -0.15), "loop": True, "texture": "spark", "color": ROSE_, "color2": CREME, "size": 0.2, "duration": 1.6, "count": 4, "speed": 0.8},
        {"kind": "aura", "anchor": "caster", "joint": "Couronne", "offset": (0, 0.2, 0), "loop": True, "texture": "leaf", "color": LIME, "color2": VERT, "size": 0.22, "duration": 2.4, "count": 3, "speed": 0.6}]},
}


def bois(clair=0.45, sombre=-0.35):
    """Trois tons d'écorce selon la face : dessus clair, dessous sombre."""
    return lambda f: "ecorce_c" if f.h > clair and f.i % 3 != 1 else "ecorce_s" if f.h < sombre else "ecorce"


def modele(m):
    pivots(m)
    tronc(m)
    for c in ("G", "D"):
        bras(m, c)
    fouet(m)
    bracelets(m)
    with m.miroir():
        jambe(m)
    tete(m)
    couronne(m)
    print("élagués", elaguer(m, ensemble=(("Tete", "Couronne"), ("Poitrine", "Coeur"))))


def pivots(m):
    for n, p in (("Racine", (0, 0, 0)), ("Bassin", (0, 0, 1.62)), ("Poitrine", (0, 0, 1.98)), ("Cou", (0, -0.25, 3.3)), ("Tete", (0, -0.78, 3.72)),
                 ("Machoire", (0, -0.85, 3.55)), ("Couronne", (0, -0.6, 4.5)), ("Coeur", (0, -0.78, 2.55))):
        m.pivot(n, p)
    m.pivot2("Epaule", (1.1, 0.02, 3.1))
    m.pivot2("Coude", (1.44, 0.12, 2.2))
    m.pivot2("Main", (1.86, -0.36, 1.42))
    m.pivot2("Hanche", (0.5, 0.05, 1.5))
    m.pivot2("Genou", (0.8, -0.06, 0.92))
    m.pivot2("Pied", (0.86, 0.06, 0.34))


# ---------------------------------------------------------------- tronc
def tronc(m):
    with m.art("Bassin"):
        m.loft([((0, 0.0, 1.12), 0.24, 0.26, 0.26), ((0, 0.0, 1.32), 0.5, 0.42, 0.42), ((0, 0.02, 1.6), 0.66, 0.5, 0.52), ((0, 0.02, 1.98), 0.55, 0.42, 0.46)],
               lambda f: "ecorce_s" if f.i != 2 else "ecorce", n=8, debut="plat", fin="plat", phase=0.5)
        p = Peau(m, ["Bassin"])
        axe = ((0, 0, 0), (0, 0, 1))
        with m.miroir():
            lame(m, p, "ecorce_c", [cyl(2, 1.38), cyl(26, 1.6), cyl(56, 1.8), cyl(88, 1.94)], [0.07, 0.15, 0.17, 0.12], [0.06, 0.12, 0.13, 0.1], axe, bouts=("coupe", "pointe"))
            lame(m, p, "ecorce", [cyl(178, 1.5), cyl(152, 1.62), cyl(118, 1.82), cyl(92, 1.96)], [0.12, 0.17, 0.16, 0.1], 0.11, axe, bouts=("coupe", "pointe"))
    with m.art("Poitrine"):
        cotes = [((0, 0.0, 1.78), 0.5, 0.4, 0.42), ((0, 0.0, 2.02), 0.56, 0.46, 0.5), ((0, 0.0, 2.3), 0.74, 0.62, 0.64), ((0, 0.02, 2.65), 0.92, 0.74, 0.76),
                 ((0, 0.05, 3.0), 0.98, 0.72, 0.8), ((0, 0.08, 3.3), 0.86, 0.58, 0.76), ((0, 0.08, 3.56), 0.52, 0.36, 0.52)]
        m.loft(cotes, lambda f: "ecorce_s" if f.h > -0.6 or f.i % 2 else "ecorce", n=10, debut="plat", fin="plat", phase=0.5, bruit=0.02)
        for bm in m.groupes.values():                                    # cavité du cœur : le devant du fût est creusé
            for v in bm.verts:
                if abs(v.co.x) < 0.45 and 2.25 < v.co.z < 3.1 and v.co.y < -0.4:
                    v.co.y += 0.24 if v.co.z < 2.9 else 0.1
        p = Peau(m, ["Poitrine"])
        axe = ((0, 0.03, 0), (0, 0, 1))
        with m.miroir():
            # poitrail tressé : quatre lames par côté, du sternum vers l'épaule
            for a, larg, role, ep in (([(3, 2.2), (42, 2.4), (92, 2.66)], 0.125, "ecorce", 0.1),
                                      ([(24, 2.52), (58, 2.74), (92, 2.92)], 0.15, "ecorce_c", 0.12),
                                      ([(20, 2.84), (52, 2.99), (84, 3.12)], 0.155, "ecorce", 0.13),
                                      ([(4, 3.02), (38, 3.14), (76, 3.32)], 0.14, "ecorce_c", 0.12)):
                lame(m, p, role, [cyl(x, z) for x, z in a], [larg * 0.75, larg, larg * 1.05, larg * 0.75] if len(a) == 4 else [larg * 0.75, larg * 1.1, larg * 0.75], ep, axe)
            # ventre en chevrons
            lame(m, p, "ecorce", [cyl(3, 1.84), cyl(30, 2.0), cyl(66, 2.14)], [0.09, 0.11, 0.07], 0.07, axe, bouts=("coupe", "pointe"))
            lame(m, p, "ecorce_c", [cyl(3, 2.06), cyl(32, 2.2), cyl(78, 2.36)], [0.09, 0.11, 0.07], 0.075, axe, bouts=("coupe", "pointe"))
            # flancs et dos : lames qui montent en éventail vers les épaules
            lame(m, p, "ecorce", [cyl(112, 2.1), cyl(117, 2.7), cyl(122, 3.3)], 0.17, 0.1, axe)
            lame(m, p, "ecorce_c", [cyl(170, 2.12), cyl(152, 2.7), cyl(140, 3.32)], [0.12, 0.21, 0.13], 0.13, axe)
            lame(m, p, "ecorce", [cyl(176, 2.62), cyl(168, 3.0), cyl(160, 3.36)], [0.1, 0.16, 0.12], 0.13, axe)
        for z, r in ((3.2, 0.13), (2.82, 0.12), (2.42, 0.11)):            # nœuds de la colonne
            q, n = p.tir(cyl(180, z), -cyl(180, 0, 1))
            coque(m, "ecorce_c", [q + n * 0.2, q + V((0, 0.06, r * 1.9)), q + V((0, 0.06, -r * 2.0)), q + V((r * 1.2, 0.02, 0.02)), q + V((-r * 1.2, 0.02, 0.02)), q + V((0, -0.08, 0))])
        p = Peau(m, ["Poitrine"])
        with m.miroir():                                                 # épines de dos
            for a, z, L, r, d in ((152, 3.42, 0.74, 0.15, (0.25, 0.62, 0.75)), (142, 3.0, 0.66, 0.14, (0.42, 0.9, 0.24)), (158, 2.66, 0.5, 0.12, (0.2, 0.95, -0.02)),
                                  (138, 2.4, 0.36, 0.1, (0.4, 0.85, -0.3))):
                q, _ = p.tir(cyl(a, z), -cyl(a, 0, 1))
                epine(m, "epine", q, d, L, r, n=4 if L > 0.6 else 3, courbure=0.12 if L > 0.4 else 0)
            tube(m, "liane_s", [(0.3, 0.42, 3.62), (0.52, 0.08, 3.62), (0.56, -0.38, 3.48), (0.46, -0.66, 3.22), (0.4, -0.72, 3.0)], [0.06, 0.09, 0.1, 0.085, 0.03], n=3, k=1, debut="rien", fin="plat")
    coeur(m)


def coeur(m):
    """Cœur de rose : pétales en gradins autour d'un cœur clair, et ses nervures de lumière qui courent sur l'écorce."""
    p = Peau(m, ["Poitrine"])
    c = V((0, -0.63, 2.58))
    demi = [(0, 0.17), (0.09, 0.3), (0.25, 0.33), (0.39, 0.2), (0.38, -0.02), (0.22, -0.22), (0, -0.42)]
    tour = demi + [(-x, z) for x, z in reversed(demi[1:-1])]
    n = V((0, -1, 0.1)).normalized()

    def anneau(k, y, dz=0.0):
        return [c + V((x * k, y + 0.16 * abs(x) * k, z * k + dz)) for x, z in tour]
    with m.art("Coeur"):
        a, b, d, e = anneau(0.97, 0.12), anneau(0.94, 0.02), anneau(0.66, -0.06), anneau(0.34, -0.07)
        for u, v, role in ((a, b, "lueur_rose"), (b, d, "lueur_rose"), (d, e, "lueur_rose_c")):
            for i in range(len(tour)):                                   # chaque secteur est un pétale : dehors = vers son bord
                k = (i + 1) % len(tour)
                o = (u[i] + u[k]) / 2 - c
                grille(m, role, [[u[i], u[k]], [v[i], v[k]]], (o.x, -0.35 if u is a else -2, o.z))
        m.dome("lueur_creme", e, n, releve=0.02, fond=0)
    with m.art("Poitrine"):                                              # lèvres d'écorce autour de la cavité
        saillie = (0.0, 0.05, 0.0, 0.06, 0.01, 0.05, 0.0, 0.05, 0.01, 0.06, 0.0, 0.05)
        fond, bord, dehors = [], [], []
        for (x, z), s in zip(tour, saillie):
            fond.append(c + V((x * 0.7, 0.16, z * 0.7)))
            bord.append(V((x * 1.12, -0.83 - s + 0.5 * x * x + 0.3 * max(0, -z - 0.05), c.z + z * 1.12)))
            q = p.tir((x * (1.75 + s * 4), -4, c.z + z * (1.6 + s * 4)), (0, 1, 0))
            dehors.append(q[0] + V((0, 0.05, 0)))
        for i in range(12):
            k = (i + 1) % 12
            o = (bord[i] + bord[k]) / 2 - c
            grille(m, "sombre", [[fond[i], fond[k]], [bord[i], bord[k]]], (-o.x, 0, -o.z))
            grille(m, "ecorce_c", [[bord[i], bord[k]], [dehors[i], dehors[k]]], (o.x * 0.5, -1, o.z * 0.5))
        p = Peau(m, ["Poitrine"])
        for sx in (1, -1):
            gauche = ([(0.3, 2.82), (0.46, 2.94), (0.46, 3.08), (0.62, 3.18)], [(0.38, 2.62), (0.56, 2.64), (0.72, 2.8)], [(0.26, 2.36), (0.44, 2.26), (0.6, 2.3)])
            droite = ([(0.28, 2.84), (0.38, 3.0), (0.34, 3.12)], [(0.4, 2.6), (0.56, 2.58), (0.66, 2.7)], [(0.3, 2.42), (0.44, 2.33), (0.58, 2.36)])
            for pts in gauche if sx > 0 else droite:
                fil = []                                                 # fissure : points serrés, tous reposés sur l'écorce
                for (x0, z0), (x1, z1) in zip(pts, pts[1:]):
                    fil += [(x0, z0), ((x0 + x1) / 2, (z0 + z1) / 2)] if len(pts) == 3 else [(x0, z0)]
                fil = [p.tir((x * sx, -4, z), (0, 1, 0))[0] for x, z in fil + [pts[-1]]]
                k = len(fil)
                lame(m, p, "lueur_rose", fil, [0.042 * (1 - 0.7 * i / k) for i in range(k)], 0.035, enfonce=0.06, arete=0)


# ---------------------------------------------------------------- bras
def bras(m, c):
    s = 1 if c == "G" else -1

    def P(x, y, z):
        return V((x * s, y, z))
    e, k, w = P(1.1, 0.02, 3.1), P(1.44, 0.12, 2.2), P(1.86, -0.36, 1.42)
    with m.art("Epaule" + c):
        m.loft([(P(0.86, 0.02, 3.2), 0.3, 0.3), (P(1.12, 0.02, 2.98), 0.34, 0.34), (P(1.3, 0.07, 2.62), 0.33, 0.31), (P(1.45, 0.11, 2.2), 0.23, 0.23)],
               "ecorce_s", n=6, debut="rien", fin="rond", bruit=0.03)
        p = Peau(m, ["Epaule" + c])
        axe = (e, k - e)
        o = V((0, 0, 0))
        for d, role in ((P(0.3, -1, 0), "ecorce_c"), (P(1, 0.1, 0), "ecorce"), (P(0.1, 1, 0), "ecorce")):
            pts = [e.lerp(k, t) + (d + o) * 0.5 for t in (0.3, 0.62, 0.95)]
            lame(m, p, role, pts, [0.14, 0.2, 0.12], [0.05, 0.1, 0.04], axe)
        # épaulière : trois lames d'écorce qui se chevauchent sur un dôme
        m.loft([(P(0.84, 0.0, 3.42), 0.34, 0.2, 0.2), (P(1.08, -0.02, 3.4), 0.5, 0.26, 0.3), (P(1.36, -0.02, 3.26), 0.52, 0.27, 0.32), (P(1.58, -0.02, 3.0), 0.4, 0.2, 0.22), (P(1.68, -0.02, 2.8), 0.24, 0.08, 0.1)],
               lambda f: "ecorce" if f.i != 1 else "ecorce_c", n=6, cote=(0, 1, 0), haut=(0, 0, 1), debut="plat", fin="plat", phase=0.5, bruit=0.03)
        q = Peau(m, ["Epaule" + c])
        cen = P(1.2, 0, 2.9)
        for pts, role in (([P(0.9, -0.5, 3.5), P(1.2, -0.56, 3.34), P(1.5, -0.5, 3.06), P(1.6, -0.4, 2.84)], "ecorce_c"),
                          ([P(0.86, -0.2, 3.7), P(1.24, -0.24, 3.62), P(1.56, -0.22, 3.36), P(1.76, -0.2, 3.02)], "ecorce"),
                          ([P(0.86, 0.3, 3.66), P(1.24, 0.34, 3.56), P(1.56, 0.32, 3.32), P(1.74, 0.24, 3.0)], "ecorce_c")):
            lame(m, q, role, pts, [0.13, 0.2, 0.2, 0.12], 0.09, (cen, V((0, 1, 0))))
        for b, d, L, r in ((P(1.4, 0.04, 3.52), P(0.4, 0.08, 1), 0.68, 0.17), (P(1.66, 0.0, 3.2), P(1, -0.1, 0.42), 0.42, 0.13), (P(1.1, 0.1, 3.62), P(-0.05, 0.1, 1), 0.38, 0.11),
                           (P(1.36, -0.5, 3.26), P(0.2, -1, 0.35), 0.24, 0.1), (P(1.44, 0.44, 3.28), P(0.35, 1, 0.35), 0.4, 0.12)):
            epine(m, "epine", b, d, L, r, n=4 if L > 0.6 else 3, courbure=0.1 if L > 0.4 else 0)
    with m.art("Coude" + c):
        ax = w - k
        m.loft([(k - ax * 0.12, 0.2, 0.2), (k.lerp(w, 0.2), 0.3, 0.3), (k.lerp(w, 0.6), 0.31, 0.33), (k.lerp(w, 1.04), 0.22, 0.23)], "ecorce_s", n=6, bruit=0.03, fin="plat")
        p = Peau(m, ["Coude" + c])
        t = ax.normalized()
        lat = t.cross(V((0, 1, 0))).normalized() * s
        av = lat.cross(t).normalized() * s
        for a, role, haut in ((0, "ecorce_c", 0.36), (62, "ecorce", 0.6), (136, "ecorce_c", 0.42), (212, "ecorce", 0.24), (288, "ecorce", 0.28)):
            d = (lat * math.cos(math.radians(a)) + av * math.sin(math.radians(a))) * -1
            r1 = p.tir(k.lerp(w, 0.98) + d * 3, -d)
            r2 = p.tir(k.lerp(w, 0.3) + d * 3, -d)
            planche(m, role, r1[0] - d * 0.03, r2[0] - t * haut + d * (0.1 + haut * 0.12), 0.19, 0.12, d, l2=0.2, pointe=0.42, biais=0.35 * (1 if a % 4 else -1))
    if c == "D":
        poing(m, P, w)
    else:
        griffe(m, P, w)


def bloc_doigt(m, role, a, b, la, lb, ea, eb, n):
    """Phalange taillée : tronc de pyramide à arêtes vives, dos éclairci."""
    a, b, n = V(a), V(b), V(n).normalized()
    t = (b - a).normalized()
    n = (n - t * n.dot(t)).normalized()
    s = t.cross(n)
    pts = []
    for c, l, e in ((a, la, ea), (b, lb, eb)):
        pts += [c + s * l + n * e * 0.2, c - s * l + n * e * 0.2, c + n * e * 1.05, c + s * l * 0.7 - n * e, c - s * l * 0.7 - n * e]
    coque(m, role, pts)


def poing(m, P, w):
    """Poing-nœud : paume en souche, quatre doigts repliés en blocs, pouce en travers."""
    with m.art("MainD"):
        m.loft([(w + V((0.0, 0.05, 0.14)), 0.2, 0.2), (P(1.93, -0.48, 1.28), 0.33, 0.3), (P(1.95, -0.58, 0.66), 0.32, 0.25)], "ecorce_s", n=6, bruit=0.03, debut="rien", fin="plat")
        for i in range(4):                                               # dos de la main, phalange repliée, bout rentré dans la paume
            x = 2.28 - i * 0.215
            r = 0.05 if i in (0, 3) else 0.0
            bloc_doigt(m, "ecorce" if i % 2 else "ecorce_c", P(1.93 + (x - 1.95) * 0.72, -0.56, 1.4), P(x, -0.86 + r, 1.04 - r), 0.1, 0.122, 0.1, 0.13, (0, -1, 0.4))
            bloc_doigt(m, "ecorce_c" if i % 2 else "ecorce", P(x, -0.88 + r, 1.02 - r), P(1.95 + (x - 1.95) * 0.86, -0.74 + r, 0.64 + r), 0.122, 0.108, 0.13, 0.13, (0, -1, -0.35))
        bloc_doigt(m, "ecorce", P(1.62, -0.44, 1.3), P(1.5, -0.8, 0.98), 0.12, 0.13, 0.13, 0.13, (-0.8, -0.5, 0.2))
        bloc_doigt(m, "ecorce_c", P(1.5, -0.8, 1.0), P(1.76, -1.03, 0.78), 0.13, 0.09, 0.12, 0.09, (-0.4, -0.9, 0.2))


def griffe(m, P, w):
    """Main gauche : petite serre de brindilles sous la manche d'écorce."""
    with m.art("MainG"):
        m.loft([(w + V((0, 0.05, 0.14)), 0.2, 0.2), (P(1.9, -0.44, 1.26), 0.24, 0.17), (P(1.93, -0.52, 1.08), 0.2, 0.13)], "ecorce_s", n=4, debut="rien", fin="plat")
        for x, y, r, L in ((2.08, -0.5, 0.075, 1.0), (1.98, -0.6, 0.08, 1.15), (1.86, -0.6, 0.08, 1.1), (1.75, -0.5, 0.07, 0.95)):
            b = P(x, y + 0.02, 1.16)
            m.loft([(b, r, r), (P(x * 1.0 + (x - 1.92) * 0.45, y - 0.1, 1.16 - 0.22 * L), r * 1.05, r), (P(x + (x - 1.92) * 0.2, y - 0.0, 1.16 - 0.46 * L), 0, 0)], lambda f: "ecorce_c" if f.i else "ecorce", n=4, debut="rien", fin="pointe")
        m.loft([(P(1.72, -0.4, 1.24), 0.08, 0.08), (P(1.58, -0.52, 1.08), 0.075, 0.07), (P(1.62, -0.66, 0.92), 0, 0)], "ecorce", n=4, debut="rien", fin="pointe")


def spirale(m, c, art, tours, depart, t0, t1, n, dehors=0.05):
    """Points d'une liane enroulée sur l'avant-bras."""
    p = Peau(m, [art])
    k, w = m.pivots["Coude" + c], m.pivots["Main" + c]
    t = (w - k).normalized()
    u = t.cross(V((1, 0, 0))).normalized()
    v = t.cross(u)
    res = []
    for i in range(n):
        f = i / (n - 1)
        a = math.radians(depart) + f * tours * math.tau
        o = k.lerp(w, t0 + (t1 - t0) * f)
        d = u * math.cos(a) + v * math.sin(a)
        r = p.tir(o + d * 3, -d)
        res.append((r[0] + d * dehors, d))
    return res


def bracelets(m):
    with m.art("CoudeD"):
        for role, tours, dep, t0, t1, n in (("liane_s", 1.25, 60, 0.1, 0.62, 8), ("liane_s", 1.2, 200, 0.95, 0.6, 8)):
            s = spirale(m, "D", "CoudeD", tours, dep, t0, t1, n, 0.06)
            pts = [q for q, _ in s]
            r = [0.03] + [0.09] * (n - 2) + [0.02]
            m.loft([(q, a, a) for q, a in zip(pts, r)], role, n=4, debut="plat", fin="plat")
            for i in range(1, n - 1, 2):
                epine(m, "epine", s[i][0], s[i][1] + V((0, 0, 0.25)), 0.17, 0.05, n=3)


def fouet(m):
    """Ronce verte : elle s'enroule sur l'avant-bras gauche, descend en S et finit par une rose."""
    peau = Peau(m, ["CoudeG"])
    bras = []
    for q in ((1.2, 0.2, 1.98), (1.26, -0.2, 2.0), (1.5, -0.42, 2.2), (1.86, -0.34, 2.42), (2.12, -0.05, 2.32), (2.2, -0.3, 2.0), (2.02, -0.72, 1.72)):
        o, n = peau.pres(q)
        bras.append(o + (V(q) - o).normalized() * 0.07)
    ctrl = [V((1.72, -0.86, 1.42)), V((1.53, -0.95, 1.08)), V((1.52, -0.98, 0.72)), V((1.75, -0.98, 0.42)), V((2.12, -0.96, 0.35)), V((2.44, -0.92, 0.52)), V((2.56, -0.9, 0.82))]
    arts = ["CoudeG"] * 6 + ["Fouet1G"] * 2 + ["Fouet2G"] * 2 + ["Fouet3G"] * 3
    ray = [0.03, 0.08, 0.1, 0.105, 0.105, 0.105, 0.105] + [0.105, 0.105, 0.105, 0.1, 0.09, 0.075, 0.055]
    tube(m, lambda f: "liane" if f.h < 0.3 else "liane_c", bras + ctrl, ray[:len(bras + ctrl)], n=4, k=2, debut="plat", fin="rond", arts=arts)
    with m.art("CoudeG"):
        for i, d in ((2, (-0.3, -1, 0.5)), (3, (0.2, -0.6, 1)), (4, (1, -0.2, 0.5)), (5, (1, -0.5, -0.4))):
            epine(m, "epine", bras[i], d, 0.24, 0.065, n=3)
    ctrl = [bras[-1]] + ctrl
    m.pivot("Fouet1G", ctrl[0])
    m.pivot("Fouet2G", ctrl[2])
    m.pivot("Fouet3G", ctrl[4])
    m.pivot("RoseG", ctrl[7])
    for art, q, d in (("Fouet1G", (1.74, -0.87, 1.42), (0.7, -0.5, 0.6)), ("Fouet1G", (1.55, -0.94, 1.12), (-1, 0, 0.45)), ("Fouet2G", (1.51, -0.97, 0.78), (-1, 0, -0.2)), ("Fouet2G", (1.62, -0.98, 0.55), (1, -0.4, 0.5)),
                      ("Fouet3G", (1.78, -0.98, 0.42), (-0.5, 0, -1)), ("Fouet3G", (2.0, -0.96, 0.37), (0.3, -0.3, 1)), ("Fouet3G", (2.16, -0.96, 0.36), (0.1, 0, -1)), ("Fouet3G", (2.42, -0.92, 0.52), (1, 0, -0.5))):
        with m.art(art):
            epine(m, "epine", q, d, 0.21, 0.062, n=3)
    rose(m, ctrl[7], V((0.12, -0.35, 1)).normalized())


def rose(m, b, axe):
    s = axe.cross(V((0, 1, 0))).normalized()
    u = axe.cross(s)

    def d(a):
        return s * math.cos(math.radians(a)) + u * math.sin(math.radians(a))
    with m.art("RoseG"):
        for i in range(4):
            feuille(m, "feuille", b + axe * 0.02, d(i * 90) + axe * -0.15, axe, 0.24, 0.07)
        for rang, (nb, r, h, e, dec, role) in enumerate(((5, 0.165, 0.29, 0.05, 0, "rose"), (3, 0.1, 0.36, 0.03, 40, "rose_c"))):
            for i in range(nb):                                          # pétales en coquille qui se recouvrent
                a = i * 360 / nb + dec
                w = 360 / nb * 0.62
                o = b + axe * 0.0
                bas = o + d(a) * 0.03
                g, c, dr = o + d(a - w) * r + axe * h * 0.62, o + d(a) * r * 1.12 + axe * h * 0.45, o + d(a + w) * r + axe * h * 0.62
                hg, hd = o + d(a - w * 0.55) * (r + e * 0.6) + axe * h, o + d(a + w * 0.45) * (r + e) + axe * h * 0.94
                coque(m, role, [bas, g, c, dr, hg, hd, o + axe * h * 0.75 + d(a) * r * 0.3])
        coque(m, "rose", [b + axe * 0.4] + [b + d(i * 90 + 20) * 0.06 + axe * 0.34 for i in range(4)] + [b + axe * 0.1])


# ---------------------------------------------------------------- jambes
def jambe(m):
    h, g, p0 = V((0.5, 0.05, 1.5)), V((0.8, -0.06, 0.92)), V((0.86, 0.06, 0.34))
    with m.art("HancheG"):
        m.loft([(V((0.38, 0.05, 1.66)), 0.28, 0.34), (V((0.62, 0.0, 1.28)), 0.35, 0.4), (V((0.81, -0.05, 0.82)), 0.21, 0.24)], "ecorce_s", n=7, bruit=0.03)
        p = Peau(m, ["HancheG"])
        axe = (h, g - h)
        for d, role in ((V((0.15, -1, 0)), "ecorce_c"), (V((1, -0.35, 0)), "ecorce"), (V((0.3, 1, 0)), "ecorce"), (V((-0.95, -0.4, 0)), "ecorce")):
            lame(m, p, role, [h.lerp(g, t) + d * 0.6 for t in (0.02, 0.45, 0.9)], [0.14, 0.2, 0.12], [0.06, 0.1, 0.05], axe)
        epine(m, "epine", V((0.94, 0.0, 1.34)), (0.7, 0.1, 0.8), 0.24, 0.09, n=4)
    with m.art("GenouG"):
        m.loft([(V((0.79, -0.05, 1.03)), 0.2, 0.2), (V((0.84, 0.0, 0.7)), 0.3, 0.32), (V((0.87, 0.06, 0.28)), 0.23, 0.25)], "ecorce_s", n=7, bruit=0.03)
        coque(m, "ecorce_c", [(0.8, -0.46, 0.9), (0.79, -0.4, 1.1), (0.64, -0.36, 0.94), (0.95, -0.36, 0.94), (0.82, -0.4, 0.68), (0.79, -0.1, 1.14), (0.6, -0.1, 0.94), (1.0, -0.1, 0.94)], sans=(0, 1, 0))
        p = Peau(m, ["GenouG"])
        axe = (g, p0 - g)
        for d, role in ((V((0.75, -0.8, 0)), "ecorce"), (V((1, 0.35, 0)), "ecorce_c"), (V((-0.3, 1, 0)), "ecorce"), (V((-0.95, -0.5, 0)), "ecorce_c")):
            lame(m, p, role, [g.lerp(p0, t) + d * 0.6 for t in (0.12, 0.55, 0.98)], [0.13, 0.18, 0.14], [0.05, 0.095, 0.05], axe)
    with m.art("PiedG"):
        m.loft([(V((0.87, 0.06, 0.46)), 0.21, 0.23), (V((0.88, 0.02, 0.2)), 0.35, 0.38), (V((0.89, -0.02, 0.0)), 0.39, 0.43)], lambda f: "ecorce" if f.i else "ecorce_s", n=7, debut="rien", fin="plat", phase=0.5)
        for dx, x, L, r in ((-0.42, 0.66, 0.86, 0.15), (0.06, 0.9, 0.96, 0.17), (0.5, 1.13, 0.82, 0.15)):       # trois orteils-racines
            b, d = V((x, -0.2, 0)), V((dx, -1, 0)).normalized()
            m.loft([(b + V((0, 0.1, 0.2)), r * 0.8, 0.14, 0.2), (b + d * L * 0.3 + V((0, 0, 0.15)), r * 1.05, 0.14, 0.15), (b + d * L * 0.6 + V((0, 0, 0.09)), r * 0.72, 0.09, 0.09), (b + d * L * 0.8 + V((0, 0, 0.02)), 0, 0, 0)],
                   lambda f: "ecorce_c" if f.i == 2 else "ecorce", n=4, debut="rien", fin="pointe", cote=d.cross(V((0, 0, 1))))


# ---------------------------------------------------------------- tête
LX = [0.0, 0.11, 0.20, 0.27, 0.35, 0.44, 0.58, 0.63]
LZ = [3.50, 3.50, 3.43, 3.60, 3.51, 3.63, 3.57, 3.52]                    # lèvre du haut en dents de scie
LY = [-1.52, -1.51, -1.47, -1.43, -1.38, -1.28, -1.04, -0.72]


def tete(m):
    with m.art("Cou"):
        m.loft([((0, 0.05, 3.14), 0.56, 0.5), ((0, -0.3, 3.5), 0.54, 0.46), ((0, -0.82, 3.82), 0.52, 0.42)], lambda f: ("ecorce", "ecorce_s")[f.i % 2] if f.h > -0.6 else "sombre", n=8, debut="rien", fin="rien", bruit=0.03)
    haut = [
        [(x * 0.6, min(-0.6, y + 0.42), z + 0.05) for x, y, z in zip(LX, LY, LZ)],
        list(zip(LX, LY, LZ)),
        list(zip([0, .10, .20, .28, .38, .50, .65, .68], [-1.60, -1.55, -1.48, -1.44, -1.43, -1.36, -1.06, -.70], [3.66, 3.66, 3.64, 3.68, 3.70, 3.72, 3.74, 3.70])),
        list(zip([0, .09, .16, .30, .42, .53, .67, .69], [-1.58, -1.53, -1.45, -1.43, -1.39, -1.26, -1.0, -.66], [3.82, 3.82, 3.80, 3.77, 3.80, 3.88, 3.92, 3.92])),
        list(zip([0, .08, .15, .30, .43, .54, .67, .69], [-1.54, -1.48, -1.32, -1.26, -1.22, -1.16, -1.0, -.66], [3.95, 3.94, 3.88, 3.92, 3.97, 4.02, 4.04, 4.04])),
        list(zip([0, .08, .15, .30, .45, .57, .68, .69], [-1.52, -1.52, -1.50, -1.47, -1.36, -1.22, -.98, -.64], [4.03, 4.01, 4.0, 4.06, 4.13, 4.17, 4.17, 4.17])),
        list(zip([0, .08, .18, .32, .46, .57, .66, .67], [-1.48, -1.49, -1.48, -1.44, -1.34, -1.18, -.94, -.62], [4.16, 4.16, 4.18, 4.24, 4.28, 4.3, 4.3, 4.3])),
        list(zip([0, .08, .20, .32, .44, .54, .60, .62], [-1.38, -1.38, -1.36, -1.32, -1.22, -1.08, -.88, -.6], [4.4, 4.42, 4.44, 4.44, 4.44, 4.44, 4.44, 4.44])),
        list(zip([0, .06, .16, .26, .36, .44, .48, .5], [-1.1, -1.1, -1.1, -1.06, -1.0, -.92, -.8, -.6], [4.5, 4.52, 4.54, 4.54, 4.54, 4.52, 4.5, 4.5])),
    ]

    def ton(i, j, c):
        if i == 0:
            return "sombre"
        if i in (3, 4) and 2 <= j <= 4:
            return "sombre"
        if j >= 6:
            return "ecorce_s" if i < 6 else "ecorce"
        if i in (1, 2):
            return "ecorce" if j in (2, 3, 5) else "ecorce_c"
        return "ecorce_c" if j in (0, 1) and i < 5 else "ecorce"
    with m.art("Tete"):
        with m.miroir():
            grille(m, "sombre", haut[:2], (0, 0, -1))
            grille(m, lambda i, j, c: ton(i + 1, j, c), haut[1:], (0.35, -1, 0.05), fil=((0.3, -1.2, 3.4), (0.3, -1.2, 4.6), 0.35))
        # crâne : masse sombre derrière le masque
        m.loft([((0, -1.12, 4.02), 0.5, 0.42, 0.46), ((0, -0.8, 4.04), 0.67, 0.5, 0.52), ((0, -0.34, 4.08), 0.5, 0.36, 0.36)], lambda f: "sombre" if f.i == 0 or f.h < -0.5 else "ecorce_s", n=8, debut="rien", fin="plat")
        with m.miroir():
            # arcades : deux planches épaisses qui plongent vers le nez
            coque(m, lambda n, c: "ecorce_c" if n.z > 0.15 or n.y < -0.75 else "ecorce", [
                (0.05, -1.60, 4.0), (0.07, -1.64, 4.07), (0.06, -1.5, 4.16), (0.32, -1.60, 4.08), (0.34, -1.6, 4.19), (0.3, -1.44, 4.31), (0.56, -1.38, 4.18), (0.6, -1.36, 4.27), (0.56, -1.2, 4.37),
                (0.72, -1.06, 4.2), (0.7, -1.0, 4.32), (0.05, -1.4, 4.02), (0.66, -0.95, 4.18), (0.32, -1.34, 4.07)])
            # pommette
            coque(m, "ecorce", [(0.34, -1.47, 3.73), (0.52, -1.36, 3.84), (0.7, -1.02, 3.9), (0.68, -1.0, 3.7), (0.46, -1.4, 3.66), (0.56, -1.32, 3.7), (0.6, -1.0, 3.62), (0.4, -1.3, 3.76), (0.62, -1.0, 3.88)])
            # planches du front, cassées
            planche(m, "ecorce_c", (0.17, -1.40, 4.22), (0.24, -1.24, 4.72), 0.13, 0.08, (0.1, -1, 0.25), l2=0.12, pointe=0.2, biais=0.9)
            planche(m, "ecorce", (0.38, -1.34, 4.26), (0.44, -1.14, 4.68), 0.1, 0.08, (0.4, -1, 0.2), l2=0.1, pointe=0.25, biais=0.8)
            planche(m, "ecorce", (0.05, -1.41, 4.18), (0.07, -1.28, 4.46), 0.07, 0.06, (0, -1, 0.2), pointe=0.3, biais=0.8)
            # oreille
            coque(m, lambda n, c: "sombre" if n.y < -0.55 else "ecorce", [(0.6, -0.92, 3.9), (0.62, -0.8, 4.2), (0.6, -0.72, 4.1), (0.94, -0.72, 4.34), (0.8, -0.8, 4.0), (0.76, -0.68, 4.1), (0.66, -0.94, 4.08)])
            corne(m)
            oeil(m)
        coque(m, "sombre", [(sx * x, y, z) for sx in (1, -1) for x, y, z in ((0.55, -0.68, 3.42), (0.6, -0.66, 3.9), (0.5, -1.1, 3.62), (0.3, -0.5, 3.45), (0.3, -0.3, 3.9))], sans=(0, 0, 1))
        # nez : coin de bois
        coque(m, lambda n, c: "ecorce_c" if n.y < -0.5 else "ecorce", [(0, -1.56, 4.12), (0.07, -1.5, 4.08), (-0.07, -1.5, 4.08), (0, -1.68, 3.86), (0.08, -1.62, 3.8), (-0.08, -1.62, 3.8), (0.15, -1.6, 3.64), (-0.15, -1.6, 3.64), (0.06, -1.71, 3.67), (-0.06, -1.71, 3.67),
                                                                            (0.12, -1.48, 3.6), (-0.12, -1.48, 3.6), (0, -1.4, 3.9)])
        bouche(m)
        fil_clair(m)
    barbe(m)


def corne(m):
    pts = [((0.4, -0.98, 4.32), 0.23), ((0.68, -0.88, 4.6), 0.2), ((0.86, -0.77, 4.92), 0.15), ((0.74, -0.62, 5.22), 0.1), ((0.79, -0.44, 5.5), 0)]
    m.loft([(p, r, r) for p, r in pts], lambda f: "ecorce_c" if f.h > 0.45 or f.i > 4 else "ecorce_s" if f.h < -0.4 else "ecorce", n=6, debut="rien", fin="pointe", bruit=0.05)
    m.loft([((0.8, -0.8, 4.82), 0.1, 0.1), ((0.98, -0.76, 4.86), 0.06, 0.06), ((1.12, -0.7, 5.0), 0, 0)], "ecorce", n=3, debut="rien", fin="pointe")


def oeil(m):
    p = Peau(m, ["Tete"])
    n = V((0.22, -1, 0.0)).normalized()

    def pose(liste, e):
        r = []
        for x, z in liste:
            t = p.tir((x, -3, z), (0, 1, 0))
            r.append(V((x, min(t[0].y, -1.2) if t else -1.24, z)))
        y0 = -1.335
        return [V((q.x, y0 + 0.22 * (q.x - 0.15) - e, q.z)) for q in r]
    a = [(0.13, 3.875), (0.24, 3.985), (0.36, 4.045), (0.485, 4.075), (0.5, 3.985), (0.42, 3.88), (0.3, 3.83), (0.2, 3.835)]
    c = (sum(x for x, _ in a) / 8, sum(z for _, z in a) / 8)
    m.dome("lueur_or", pose(a, 0.0), n, releve=0.03, fond=0.06)
    m.dome("lueur_creme", pose([(c[0] + (x - c[0]) * 0.5, c[1] + (z - c[1]) * 0.52) for x, z in a], 0.035), n, releve=0.012, fond=0)


def bouche(m):
    """Lueur derrière la fente en dents de scie, à deux faces (elle reste visible gueule ouverte)."""
    x = LX[:6]
    h = [V((a, y + 0.055, z + 0.05)) for a, y, z in zip(x, LY, LZ)]
    b = [V((a, y + 0.055, z - 0.15)) for a, y, z in zip(x, LY, LZ)]
    with m.miroir():
        grille(m, "lueur_or", [h, b], (0, -1, 0))
        grille(m, "lueur_or", [[p + V((0, 0.05, 0)) for p in h], [p + V((0, 0.05, 0)) for p in b]], (0, 1, 0))
        grille(m, "lueur_or", [b, [p + V((0, 0.05, 0)) for p in b]], (0, 0, -1))
        grille(m, "lueur_or", [[h[-1], b[-1]], [h[-1] + V((0, 0.05, 0)), b[-1] + V((0, 0.05, 0))]], (1, 0, 0))


def fil_clair(m):
    """Cœur clair de la fente, comme une braise."""
    x = LX[:5]
    with m.miroir():
        h, b = ([V((a, y + 0.04, z + d)) for a, y, z in zip(x, LY, LZ)] for d in (-0.035, -0.085))
        grille(m, "lueur_creme", [h, b], (0, -1, 0))


def barbe(m):
    """Mâchoire en racine : lèvre dentée, sept lames de bois qui pendent."""
    J = [z - 0.12 for z in LZ]
    J[6], J[7] = 3.6, 3.62
    X = LX[:6] + [0.565, 0.6]
    with m.art("Machoire"):
        with m.miroir():
            y = LY
            levre = [(x, a + 0.01, z) for x, a, z in zip(X, y, J)]
            grille(m, "sombre", [[(x * 0.9, a + 0.2, z - 0.03) for x, a, z in zip(X, y, J)], levre], (0, 0, 1))
            grille(m, lambda i, j, c: "ecorce" if j % 2 else "ecorce_c", [
                levre,
                [(x, a + 0.02, z) for x, a, z in zip([0, .11, .2, .28, .36, .45, .55, .59], y, [3.1, 3.1, 3.12, 3.14, 3.16, 3.18, 3.24, 3.3])],
            ], (0.35, -1, 0.0), fil=((0.3, -1.2, 3.7), (0.3, -1.2, 3.0), 0.35))
        coque(m, "sombre", [(sx * x, y, z) for sx in (1, -1) for x, y, z in ((0.48, -1.2, 3.17), (0.57, -0.76, 3.28), (0.58, -0.74, 3.5), (0.5, -1.0, 3.42), (0.22, -1.46, 3.11), (0.2, -1.3, 3.34))], sans=(0, 0, 1))
        for x, z0, z1, l, r in ((0.0, 3.36, 3.0, 0.115, "ecorce_c"), (0.2, 3.3, 3.03, 0.1, "ecorce"), (0.37, 3.34, 3.1, 0.095, "ecorce_c"), (0.52, 3.4, 3.2, 0.09, "ecorce")):
            for s in ((1, -1) if x else (1,)):
                yy = -1.53 + 1.3 * x * x
                nn = V((x * s * 1.5, -1, 0))
                planche(m, r, (x * s, yy, z0), (x * s * 0.96, yy + 0.08, z1), l, 0.055, nn, l2=l * 0.9, pointe=0.4, biais=0.1 * s)


# ---------------------------------------------------------------- couronne de feuilles
def couronne(m):
    """Touffe de feuilles : éventail dressé devant, bouquets sur les tempes, tuiles rayonnantes sur la nuque (en étoile vue de dessus)."""
    with m.art("Couronne"):
        m.loft([((0, -0.5, 4.16), 0.58, 0.44, 0.44), ((0, -0.5, 4.56), 0.56, 0.42, 0.52), ((0, -0.45, 4.92), 0.2, 0.2, 0.24)], "feuille", n=6, debut="plat", fin="plat")

        def pose(role, b, d, n, L, l):
            feuille(m, role, b, d, n, L, l, pli=0.2, dessous="feuille")
        for i, a in enumerate((-46, -16, 20, 50)):                      # éventail de devant, puis un second rang plus haut
            t = math.radians(a)
            pose("feuille_c", (math.sin(t) * 0.26, -1.16, 4.42 + (i % 2) * 0.05), (math.sin(t), 0.45, math.cos(t)), (math.sin(t) * 0.4, -1, 0.6), 0.6, 0.18)
        for i, a in enumerate((-62, -32, 2, 34, 64)):
            t = math.radians(a)
            pose("feuille" if i % 2 else "feuille_c", (math.sin(t) * 0.3, -0.9, 4.6 + 0.1 * math.cos(t)), (math.sin(t), 0.4, math.cos(t)), (math.sin(t) * 0.4, -1, 0.6), 0.62, 0.2)
        with m.miroir():
            for a, z, y, L, r in ((74, 4.5, -0.74, 0.72, "feuille_c"), (98, 4.38, -0.76, 0.74, "feuille")):
                t = math.radians(a)
                pose(r, (0.46, y, z), (math.sin(t), 0.12, math.cos(t)), (0.25, -1, 0.35), L, 0.185)
        haut = V((0, -0.4, 4.9))
        for i in range(6):                                              # étoile du sommet
            t = math.radians(i * 60 + 30)
            d = V((math.sin(t), -math.cos(t) * 0.9, -0.16 + 0.34 * math.cos(t)))
            pose("feuille_c", haut + d * 0.05, d, (0, 0.45, 1), 0.46, 0.165)
        for z, r, nb, el, L, role in ((4.72, 0.42, 5, -28, 0.54, "feuille"), (4.44, 0.5, 6, -50, 0.5, "feuille_c")):
            for i in range(nb):                                         # tuiles de la nuque
                a = math.radians(180 + (i - (nb - 1) / 2) * 180 / nb)
                h = V((math.sin(a), -math.cos(a), 0))
                e = math.radians(el + (i % 2) * 8)
                pose(role, V((h.x * r, -0.5 + h.y * r, z)), h * math.cos(e) + V((0, 0, math.sin(e))), h * 0.7 + V((0, 0, 0.7)), L, 0.21)

THEME = "nature"
JEU = {"m1": "griffes", "allure": "lourd", "cone": {"variante": "attrape", "effet": "saignement"}, "charge": {"variante": "ruee"}}
