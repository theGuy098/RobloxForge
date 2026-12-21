"""Rigge les 38 monstres des fiches : une pièce par articulation, sur le squelette du morphotype.

Lancement (depuis la racine du dépôt) :
  tools/blender/blender --background --python tools/monstres/rig_fiches.py -- [budget_triangles] [NN ...]

Pour chaque monstre `assets_src/monstres/NN_slug/*.blend` :
- matérialise les pièces de la collection `monster_*` (monde), les tourne pour que le museau regarde vers -Y
  (repère de rigs.lua : Z haut, avant -Y, gauche +X, origine au sol au centre), pose le monstre au sol ;
- choisit le morphotype (squelettes.lua) et rattache chaque pièce à une articulation (nom de la pièce
  d'abord, géométrie ensuite) ; les pièces de membres sont coupées en segments (haut, milieu, bas) ;
- calcule les pivots des articulations ;
- fusionne par (articulation, matériau), décime, nomme `Monstre_<id>__<Articulation>__<rôle>` ;
- écrit art/export/rigs_fiches/<id>.glb et art/export/rigs_fiches/<id>.json (morphotype, pivots, centres
  des pièces, affectation pièce -> articulation, cap détecté).
`tools/monstres/gen_rigs_fiches.py` assemble ensuite les JSON en `src/shared/data/monstres/rigs_fiches.lua`.
Ne touche jamais aux fiches ni aux .blend d'origine.
"""
import bpy, bmesh, sys, json, re, pathlib, math
import numpy as np
from mathutils import Vector

ARGV = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
BUDGET = 3000
NUMEROS = []
for a in ARGV:
    if re.fullmatch(r"\d{4,}", a):
        BUDGET = int(a)
    elif re.fullmatch(r"\d{1,2}", a):
        NUMEROS.append(int(a))

DEPOT = pathlib.Path(__file__).resolve().parents[2]
SRC = DEPOT / "assets_src" / "monstres"
SORTIE = DEPOT / "art" / "export" / "rigs_fiches"
CONFIG = json.loads((pathlib.Path(__file__).with_name("rig_config.json")).read_text())
SQUELETTES = json.loads((pathlib.Path(__file__).with_name("squelettes.json")).read_text())

# ---------------------------------------------------------------- noms de pièces
def mots(nom):
    return set(re.split(r"[^a-z]+", nom.lower()))

def contient(nom, motifs):
    n = nom.lower()
    return any(re.search(m, n) for m in motifs)

K_JAW = [r"jaw", r"mandib", r"chin", r"tongue", r"lower_?lip"]
K_NECK = [r"neck", r"throat", r"collar", r"nape"]
K_HEAD = [r"head", r"skull", r"face", r"crest", r"horn", r"antler", r"\bear", r"_ear", r"eye", r"beak", r"\bbill",
          r"snout", r"muzzle", r"nose", r"tooth", r"teeth", r"fang", r"tusk", r"brow", r"pupil", r"cheek",
          r"forehead", r"visor", r"helm", r"mask", r"hat\b", r"gill", r"mouth", r"lip", r"nostril", r"whisker",
          r"\btop_?knot", r"\bbonnet", r"\bcap\b", r"trunk"]
K_TAIL = [r"tail", r"stinger", r"\bdard"]
K_WING = [r"wing", r"feather", r"slat", r"membrane", r"pinion", r"fan_", r"(?<!dorsal_)fin(?![a-z])", r"flipper", r"pectoral", r"pec_"]
K_FOREARM = [r"forearm", r"elbow", r"bracer", r"gauntlet", r"wrist"]
K_ARM = [r"shoulder", r"\barm", r"_arm", r"bicep", r"pauldron", r"epaul"]
K_HAND = [r"fist", r"hand", r"palm", r"finger", r"thumb", r"knuckle", r"roll", r"\bpaw_front", r"handle"]
K_FOOT = [r"hoof", r"foot", r"feet", r"boot", r"toe", r"\bpaw", r"talon", r"sole"]
K_CLAW = [r"claw", r"nail", r"talon"]
K_LEG = [r"\bleg", r"_leg", r"thigh", r"knee", r"shin", r"calf", r"haunch", r"femur"]
K_BODY = [r"body", r"torso", r"chest", r"hips", r"pelvis", r"belly", r"core", r"rump", r"abdomen", r"thorax",
          r"\bback\b", r"spine", r"bib", r"stomach", r"waist", r"trunk_?core"]
K_FACE = [r"beak", r"\bbill", r"snout", r"muzzle", r"nose", r"jaw", r"mouth", r"tongue", r"tusk", r"fang",
          r"eye", r"maw", r"\blip"]


def kind(nom):
    n = nom.lower()
    if contient(n, K_JAW) and not contient(n, [r"jaw_?r\b"] if False else []):
        return "jaw"
    if contient(n, K_NECK):
        return "neck"
    if contient(n, K_TAIL):
        return "tail"
    if contient(n, K_WING):
        return "wing"
    if contient(n, K_FOREARM):
        return "forearm"
    if contient(n, K_HAND):
        return "hand"
    if contient(n, K_FOOT):
        return "foot"
    if contient(n, K_CLAW):
        return "claw"
    if contient(n, K_LEG):
        return "leg"
    if contient(n, K_ARM):
        return "arm"
    if contient(n, K_HEAD):
        return "head"
    if contient(n, K_BODY):
        return "body"
    return "autre"


# ---------------------------------------------------------------- géométrie
class Piece:
    def __init__(self, nom, v, tris, mat, faces):
        self.nom = nom
        self.v = v          # N x 3, monde
        self.faces = faces  # liste d'index (polygones), pour la coupe
        self.tris = tris
        self.mat = mat
        self.kind = kind(nom)
        self.bone = None
        self.me = None

    @property
    def c(self):
        return self.v.mean(axis=0)

    @property
    def lo(self):
        return self.v.min(axis=0)

    @property
    def hi(self):
        return self.v.max(axis=0)


def triangles(objs):
    return sum(sum(max(1, len(p.vertices) - 2) for p in o.data.polygons) for o in objs if o.type == "MESH")


def charger(dossier):
    blends = sorted(dossier.glob("*.blend"))
    bpy.ops.wm.open_mainfile(filepath=str(blends[0]))
    coll = bpy.data.collections.get(f"monster_{dossier.name}") or next(
        (c for c in bpy.data.collections if c.name.startswith("monster_")), None)
    meshes = [o for o in coll.all_objects if o.type == "MESH"]
    deps = bpy.context.evaluated_depsgraph_get()
    pieces = []
    for o in meshes:
        ev = o.evaluated_get(deps)
        me = bpy.data.meshes.new_from_object(ev, depsgraph=deps)
        me.transform(o.matrix_world)
        if len(me.vertices) == 0:
            continue
        mats = [s.material for s in o.material_slots if s.material]
        v = np.array([tuple(x.co) for x in me.vertices])
        p = Piece(o.name, v, triangles([bpy.data.objects.new("t", me)]), mats[0].name if mats else "sans_materiau", None)
        p.me = me
        p.mats = mats
        pieces.append(p)
    return pieces


def cap_detecte(pieces, cfg):
    """Angle (radians, autour de Z) à appliquer pour que le museau regarde vers -Y."""
    if "cap_deg" in cfg:
        return math.radians(cfg["cap_deg"])
    face = [p for p in pieces if contient(p.nom, K_FACE)]
    if not face:
        face = [p for p in pieces if contient(p.nom, [r"head", r"skull"])]
    corps = [p for p in pieces if p.kind == "body"] or pieces
    poids = lambda p: float(np.prod(np.maximum(p.hi - p.lo, 1e-3)))
    B = sum((p.c * poids(p) for p in corps), np.zeros(3)) / sum(poids(p) for p in corps)
    if not face:
        return 0.0
    F = sum((p.c * poids(p) for p in face), np.zeros(3)) / sum(poids(p) for p in face)
    d = np.array([F[0] - B[0], F[1] - B[1]])
    if np.linalg.norm(d) < 1e-3:
        return 0.0
    # Direction actuelle : angle de d ; on veut -Y (angle -90 degrés).
    cur = math.atan2(d[1], d[0])
    return -math.pi / 2 - cur


def tourner_poser(pieces, angle):
    c, s = math.cos(angle), math.sin(angle)
    R = np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])
    for p in pieces:
        p.v = p.v @ R.T
    tout = np.vstack([p.v for p in pieces])
    lo, hi = tout.min(axis=0), tout.max(axis=0)
    # Origine : centre du tronc (pièces « corps », sinon toutes), pas de la boîte, qui dérive avec les ornements.
    tronc = [p for p in pieces if p.kind == "body"] or pieces
    poids = [float(np.prod(np.maximum(p.hi - p.lo, 1e-3))) ** 0.5 for p in tronc]
    cxy = sum((p.c * w for p, w in zip(tronc, poids)), np.zeros(3)) / sum(poids)
    off = np.array([cxy[0], cxy[1], lo[2]])
    for p in pieces:
        p.v = p.v - off
    return R, off


def clamp_dans_boite(pt, lo, hi):
    return np.minimum(np.maximum(pt, lo), hi)


def boite(ps):
    if not ps:
        return None
    return np.min([p.lo for p in ps], axis=0), np.max([p.hi for p in ps], axis=0)


# ---------------------------------------------------------------- affectation
def cote(x, eps=0.02):
    return "G" if x > eps else ("D" if x < -eps else None)


def segmenter(p, bas, haut):
    """Coupe une pièce de membre à deux altitudes : renvoie [(piece_haute, piece_milieu, piece_basse)] via faces."""
    return None


def assigner(pieces, morpho, cfg):
    """Pose p.bone pour chaque pièce. Renvoie la liste (éventuellement augmentée par la coupe des jambes)."""
    os_ = [b for b, _ in SQUELETTES[morpho]]
    tout = np.vstack([p.v for p in pieces])
    lo, hi = tout.min(axis=0), tout.max(axis=0)
    H = hi[2] - lo[2]
    L = hi[1] - lo[1]
    for p in pieces:
        c = p.c
        k = p.kind
        # Les griffes : pied si basses, main sinon.
        if k == "claw":
            k = "foot" if c[2] < lo[2] + 0.22 * H else "hand"
        p.k = k
    corps = [p for p in pieces if p.k == "body"]
    cb = boite(corps) or (lo, hi)
    cy = (cb[0][1] + cb[1][1]) / 2
    cz = (cb[0][2] + cb[1][2]) / 2

    def cote_p(p):
        return cote(p.c[0])

    def avant(p):
        n = p.nom.lower()
        if re.search(r"front|fore|\bfr\b|_fr_", n):
            return True
        if re.search(r"rear|hind|\bba?ck_|_bk", n):
            return False
        return p.c[1] < cy

    cote_default = lambda p: cote_p(p) or ("G" if "left" in p.nom.lower() else "D")

    for p in pieces:
        k = p.k
        b = None
        if morpho == "Quadrupede":
            if k in ("leg", "arm", "forearm", "hand", "foot"):
                a = "Av" if avant(p) else "Ar"
                s = cote_default(p)
                if k == "foot":
                    b = ("Patte" + a + s)
                elif k == "leg" or k == "arm" or k == "forearm" or k == "hand":
                    b = ("Epaule" if a == "Av" else "Hanche") + a + s
                    b = b.replace("EpauleAv", "EpauleAv").replace("HancheAr", "HancheAr")
                    b = ("EpauleAv" if a == "Av" else "HancheAr") + s
                    p.membre = ("Av" if a == "Av" else "Ar", s)
            elif k == "jaw":
                b = "Machoire"
            elif k == "head":
                b = "Tete"
            elif k == "neck":
                b = "Cou"
            elif k == "tail":
                b = "Queue1"
            elif k == "wing":
                b = "Poitrine"
        elif morpho in ("Bipede", "BipedeBestial", "Massif"):
            main = "Poing" if morpho == "Massif" else "Main"
            pied = "Pied"
            if k in ("leg", "foot"):
                s = cote_default(p)
                b = ("Hanche" if k == "leg" else "Pied") + s
                p.membre = ("Jambe", s)
            elif k in ("arm", "forearm", "hand"):
                s = cote_default(p)
                b = {"arm": "Epaule", "forearm": "Coude", "hand": main}[k] + s
                p.membre = ("Bras", s)
            elif k == "jaw":
                b = "Machoire" if "Machoire" in os_ else "Tete"
            elif k == "head":
                b = "Tete"
            elif k == "neck":
                b = "Cou" if "Cou" in os_ else "Tete"
            elif k == "tail":
                b = "Bassin"
            elif k == "wing":
                b = "Poitrine"
        elif morpho == "Volant":
            if k == "wing" or k in ("arm", "forearm"):
                s = cote_default(p)
                b = "Aile" + s
                p.membre = ("Aile", s)
            elif k in ("leg", "foot", "hand") and p.c[2] < lo[2] + 0.45 * H:
                b = "Serre" + cote_default(p)
            elif k in ("head", "jaw", "neck"):
                b = "Tete"
            else:
                b = None if k in ("autre",) else ("Corps" if k in ("body", "tail", "leg", "foot", "hand", "claw") else None)
        elif morpho == "Flottant":
            if k in ("arm", "forearm", "hand"):
                b = "Bras" + cote_default(p)
                p.membre = ("Bras", cote_default(p))
            elif k in ("head", "jaw", "neck"):
                b = "Tete"
            else:
                b = "Corps" if k in ("body", "tail", "leg", "foot", "wing") else None
        p.bone = b if b in os_ else None
        for motif, cible in cfg.get("regles", []):
            if re.search(motif, p.nom.lower()):
                sd = cote_default(p)
                p.bone = cible.replace("{s}", sd)
                if cible.startswith("Aile"):
                    p.membre = ("Aile", sd)
                elif cible.startswith("Bras"):
                    p.membre = ("Bras", sd)
        if p.nom in cfg.get("force", {}):
            p.bone = cfg["force"][p.nom]
    return os_


def pivots_et_reste(pieces, morpho, os_, cfg):
    """Calcule les pivots ; affecte les pièces restantes à l'articulation la plus proche ; coupe les membres."""
    tout = np.vstack([p.v for p in pieces])
    lo, hi = tout.min(axis=0), tout.max(axis=0)
    H = hi[2] - lo[2]
    par = {b: pa for b, pa in SQUELETTES[morpho]}
    piv = {"Racine": np.zeros(3)}
    groupe = lambda b: [p for p in pieces if p.bone == b]
    corps = [p for p in pieces if p.k == "body"] or [p for p in pieces if p.bone in ("Bassin", "Poitrine", "Corps")] or pieces
    cb = boite(corps)
    cx = 0.0
    cy = (cb[0][1] + cb[1][1]) / 2
    cz = (cb[0][2] + cb[1][2]) / 2
    ylen = cb[1][1] - cb[0][1]
    tete = [p for p in pieces if p.bone == "Tete"]
    tb = boite(tete)

    def p_(x, y, z):
        return np.array([x, y, z], dtype=float)

    # --- troncs
    if morpho == "Quadrupede":
        piv["Bassin"] = p_(cx, cb[1][1] - 0.28 * ylen, cz)
        piv["Poitrine"] = p_(cx, cb[0][1] + 0.28 * ylen, cz)
        piv["Colonne"] = p_(cx, cy, cb[1][2] - 0.2 * (cb[1][2] - cb[0][2]))
        neck = groupe("Cou")
        piv["Cou"] = clamp_dans_boite(piv["Poitrine"] + p_(0, -0.1 * ylen, 0.15 * (cb[1][2] - cb[0][2])), *boite(neck)) if neck else piv["Poitrine"] + p_(0, -0.2 * ylen, 0.1 * H)
        if tb:
            piv["Tete"] = clamp_dans_boite(piv["Cou"], tb[0], tb[1]) if False else p_(cx, tb[1][1] - 0.15 * (tb[1][1] - tb[0][1]), tb[0][2] + 0.35 * (tb[1][2] - tb[0][2]))
        else:
            piv["Tete"] = piv["Cou"] + p_(0, -0.2 * ylen, 0)
        jaw = groupe("Machoire")
        piv["Machoire"] = p_(cx, boite(jaw)[1][1] - 0.1 * (boite(jaw)[1][1] - boite(jaw)[0][1]), boite(jaw)[1][2]) if jaw else piv["Tete"]
        tail = groupe("Queue1")
        if tail:
            tbx = boite(tail)
            piv["Queue1"] = clamp_dans_boite(piv["Bassin"], tbx[0], tbx[1])
            piv["Queue2"] = p_((tbx[0][0] + tbx[1][0]) / 2, tbx[0][1] + 0.5 * (tbx[1][1] - tbx[0][1]) if tbx[0][1] > cy else (tbx[0][1] + tbx[1][1]) / 2, (tbx[0][2] + tbx[1][2]) / 2)
        else:
            piv["Queue1"] = piv["Bassin"] + p_(0, 0.2 * ylen, 0)
            piv["Queue2"] = piv["Queue1"] + p_(0, 0.2 * ylen, 0)
        # Pattes : par (avant/arrière, côté)
        for a in ("Av", "Ar"):
            for s in ("G", "D"):
                ps = [p for p in pieces if getattr(p, "membre", None) == (a, s)]
                ep = ("EpauleAv" if a == "Av" else "HancheAr") + s
                co = ("CoudeAv" if a == "Av" else "GenouAr") + s
                pa = ("PatteAv" if a == "Av" else "PatteAr") + s
                pieds = [p for p in pieces if p.bone == pa]
                allp = ps + pieds
                if allp:
                    b = boite(allp)
                    xc = (b[0][0] + b[1][0]) / 2
                    yc = (b[0][1] + b[1][1]) / 2
                    ztop = min(b[1][2], cb[1][2])
                    zbot = b[0][2]
                else:
                    xc = (0.25 if s == "G" else -0.25) * (hi[0] - lo[0])
                    yc = piv["Poitrine"][1] if a == "Av" else piv["Bassin"][1]
                    ztop, zbot = cz, 0.0
                piv[ep] = p_(xc, yc, ztop - 0.05 * (ztop - zbot))
                piv[co] = p_(xc, yc, zbot + 0.52 * (ztop - zbot))
                piv[pa] = p_(xc, yc, zbot + 0.2 * (ztop - zbot))
                for p in ps:
                    p.coupe = (piv[co][2], piv[pa][2], [ep, co, pa])
    elif morpho in ("Bipede", "BipedeBestial", "Massif"):
        main = "Poing" if morpho == "Massif" else "Main"
        piv["Bassin"] = p_(cx, cy, cb[0][2] + 0.25 * (cb[1][2] - cb[0][2]))
        piv["Poitrine"] = p_(cx, cy, cb[0][2] + 0.5 * (cb[1][2] - cb[0][2]))
        if "Cou" in os_:
            neck = groupe("Cou")
            piv["Cou"] = p_(cx, cy, cb[1][2] - 0.05 * (cb[1][2] - cb[0][2])) if not neck else clamp_dans_boite(p_(cx, cy, cb[1][2]), *boite(neck))
        top = piv.get("Cou", piv["Poitrine"])
        piv["Tete"] = p_(cx, tb[0][1] + 0.5 * (tb[1][1] - tb[0][1]), tb[0][2] + 0.1 * (tb[1][2] - tb[0][2])) if tb else top + p_(0, 0, 0.1 * H)
        if "Machoire" in os_:
            jaw = groupe("Machoire")
            piv["Machoire"] = p_(cx, boite(jaw)[1][1], boite(jaw)[1][2]) if jaw else piv["Tete"]
        for s in ("G", "D"):
            for (kind_, a, b_, c_) in (("Bras", "Epaule" + s, "Coude" + s, main + s), ("Jambe", "Hanche" + s, "Genou" + s, "Pied" + s)):
                ps = [p for p in pieces if getattr(p, "membre", None) == (kind_, s)]
                if kind_ == "Jambe":
                    ps = ps  # inclut les pieds
                if ps:
                    bx = boite(ps)
                    xc = (bx[0][0] + bx[1][0]) / 2
                    yc = (bx[0][1] + bx[1][1]) / 2
                    ztop, zbot = bx[1][2], bx[0][2]
                else:
                    xc = (0.3 if s == "G" else -0.3) * (hi[0] - lo[0])
                    yc = cy
                    ztop, zbot = (cb[1][2], cb[0][2]) if kind_ == "Bras" else (cb[0][2] + 0.1 * H, 0.0)
                if kind_ == "Bras":
                    # épaule en haut du membre, mais jamais au-dessus du haut du torse
                    ztop = min(ztop, cb[1][2] + 0.05 * H)
                    piv[a] = p_(xc, yc, ztop - 0.12 * (ztop - zbot))
                    piv[b_] = p_(xc, yc, zbot + 0.5 * (ztop - zbot))
                    piv[c_] = p_(xc, yc, zbot + 0.2 * (ztop - zbot))
                else:
                    ztop = min(ztop, cb[0][2] + 0.5 * (cb[1][2] - cb[0][2]))
                    piv[a] = p_(xc, yc, ztop)
                    piv[b_] = p_(xc, yc, zbot + 0.55 * (ztop - zbot))
                    piv[c_] = p_(xc, yc, zbot + 0.12 * (ztop - zbot))
                for p in ps:
                    p.coupe = (piv[b_][2], piv[c_][2], [a, b_, c_])
    elif morpho == "Volant":
        piv["Corps"] = p_(cx, cy, cz)
        piv["Tete"] = p_(cx, tb[1][1] - 0.1 * (tb[1][1] - tb[0][1]), (tb[0][2] + tb[1][2]) / 2) if tb else piv["Corps"] + p_(0, -0.3 * ylen, 0.1 * H)
        for s in ("G", "D"):
            ps = [p for p in pieces if getattr(p, "membre", None) == ("Aile", s)]
            if ps:
                bx = boite(ps)
                inner = bx[0][0] if s == "G" else bx[1][0]
                inner = max(bx[0][0], min(bx[1][0], 0.08 * (hi[0] - lo[0]) * (1 if s == "G" else -1)))
                piv["Aile" + s] = p_(inner, cy, (bx[0][2] + bx[1][2]) / 2 if False else cz + 0.1 * (cb[1][2] - cb[0][2]))
                demi = (bx[1][0] if s == "G" else -bx[0][0]) - abs(inner)
                x_mi = inner + (0.5 * demi if s == "G" else -0.5 * demi)
                piv["BoutAile" + s] = p_(x_mi, (bx[0][1] + bx[1][1]) / 2, (bx[0][2] + bx[1][2]) / 2)
                for p in ps:
                    p.bout = x_mi
            else:
                piv["Aile" + s] = p_(0.1 * (1 if s == "G" else -1), cy, cz)
                piv["BoutAile" + s] = piv["Aile" + s] + p_(0.3 * (1 if s == "G" else -1), 0, 0)
            sr = groupe("Serre" + s)
            if sr:
                bx = boite(sr)
                piv["Serre" + s] = p_((bx[0][0] + bx[1][0]) / 2, (bx[0][1] + bx[1][1]) / 2, bx[1][2])
            else:
                piv["Serre" + s] = p_(0.15 * (1 if s == "G" else -1), cy, lo[2] + 0.2 * H)
    elif morpho == "Flottant":
        piv["Corps"] = p_(cx, cy, cz)
        piv["Tete"] = p_(cx, (tb[0][1] + tb[1][1]) / 2, (tb[0][2] + tb[1][2]) / 2) if tb else piv["Corps"] + p_(0, 0, 0.3 * H)
        for s in ("G", "D"):
            ps = [p for p in pieces if getattr(p, "membre", None) == ("Bras", s)]
            if ps:
                bx = boite(ps)
                piv["Bras" + s] = clamp_dans_boite(piv["Corps"], bx[0], bx[1])
            else:
                piv["Bras" + s] = piv["Corps"] + p_(0.25 * (1 if s == "G" else -1) * (hi[0] - lo[0]), 0, 0)
    # --- Articulations manquantes : sur celle du parent.
    for b in os_:
        if b not in piv:
            piv[b] = piv.get(par[b], np.zeros(3)).copy()
    return piv


def decouper(pieces, piv, morpho):
    """Coupe les pièces de membres en segments rattachés aux articulations de la chaîne (haut, milieu, bas)."""
    sortie = []
    for p in pieces:
        coupe = getattr(p, "coupe", None)
        if coupe is None or p.k not in ("leg",) and not (p.k in ("arm",) and False):
            sortie.append(p)
            continue
        zc, zp, chaine = coupe  # seuils haut/milieu et milieu/bas
        # Les pièces « jambe » uniques sont coupées ; les pièces déjà basses (pied, griffe) ne le sont pas.
        bm = bmesh.new()
        bm.from_mesh(p.me)
        bm.verts.ensure_lookup_table()
        # Le maillage a déjà été transformé en monde, mais pas tourné : on réinjecte p.v.
        for v, w in zip(bm.verts, p.v):
            v.co = Vector(w)
        geom = bm.verts[:] + bm.edges[:] + bm.faces[:]
        for z in (zc, zp):
            res = bmesh.ops.bisect_plane(bm, geom=bm.verts[:] + bm.edges[:] + bm.faces[:], plane_co=(0, 0, z), plane_no=(0, 0, 1))
        seg = {0: [], 1: [], 2: []}
        for f in bm.faces:
            z = f.calc_center_median().z
            i = 0 if z >= zc else (1 if z >= zp else 2)
            seg[i].append(f.index)
        for i, idx in seg.items():
            if not idx:
                continue
            b2 = bm.copy()
            b2.faces.ensure_lookup_table()
            garde = set(idx)
            sup = [f for f in b2.faces if f.index not in garde]
            bmesh.ops.delete(b2, geom=sup, context="FACES")
            sup = [v for v in b2.verts if not v.link_faces]
            bmesh.ops.delete(b2, geom=sup, context="VERTS")
            me = bpy.data.meshes.new(p.nom + f"_s{i}")
            b2.to_mesh(me)
            b2.free()
            n = Piece(p.nom + f"_s{i}", np.array([tuple(v.co) for v in me.vertices]), 1, p.mat, None)
            n.me = me
            n.mats = p.mats
            n.kind = p.kind
            n.k = p.k
            n.bone = chaine[i]
            n.membre = getattr(p, "membre", None)
            sortie.append(n)
        bm.free()
    return sortie


def finaliser_affectations(pieces, piv, os_, morpho):
    """Pièces sans articulation : la plus proche (centre -> pivot), les membres pesant plus lourd."""
    tronc = [b for b in os_ if not re.search(r"Epaule|Coude|Main|Poing|Hanche|Genou|Pied|Patte|Aile|Serre|Bras|Queue2|Machoire", b)]
    for p in pieces:
        if p.bone is not None:
            continue
        if morpho == "Volant" and p.k == "wing":
            p.bone = "Corps"
        cands = [b for b in tronc if not (p.k == "body" and b in ("Tete", "Cou", "Machoire"))] or tronc
        d = {b: float(np.linalg.norm(p.c - piv[b])) for b in cands}
        # Une pièce haute près de la tête va à la tête.
        p.bone = min(d, key=d.get)
    # Ailes : séparer bout/racine
    if morpho == "Volant":
        for p in pieces:
            if p.bone in ("AileG", "AileD"):
                s = p.bone[-1]
                x_mi = piv["BoutAile" + s][0]
                if (p.c[0] > x_mi) if s == "G" else (p.c[0] < x_mi):
                    p.bone = "BoutAile" + s
    return pieces


# ---------------------------------------------------------------- export
def exporter(dossier):
    m = re.fullmatch(r"(\d\d)_(.+)", dossier.name)
    num, slug = int(m.group(1)), m.group(2)
    cfg = CONFIG.get(m.group(1), {})
    morpho = cfg.get("morphotype", "Quadrupede")
    pieces = charger(dossier)
    angle = cap_detecte(pieces, cfg)
    R, off = tourner_poser(pieces, angle)
    os_ = assigner(pieces, morpho, cfg)
    piv = pivots_et_reste(pieces, morpho, os_, cfg)
    pieces = decouper(pieces, piv, morpho)
    pieces = finaliser_affectations(pieces, piv, os_, morpho)

    # Fusion (articulation, matériau) dans une scène propre.
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o, do_unlink=True)
    groupes = {}
    for p in pieces:
        groupes.setdefault((p.bone, p.mat), []).append(p)
    objets = []
    for (bone, mat), ps in groupes.items():
        bm = bmesh.new()
        for p in ps:
            b2 = bmesh.new()
            # sommets déjà en monde tourné (p.v) ; faces d'après le maillage
            vs = [b2.verts.new(tuple(v)) for v in p.v]
            b2.verts.ensure_lookup_table()
            for poly in p.me.polygons:
                try:
                    b2.faces.new([vs[i] for i in poly.vertices])
                except ValueError:
                    pass
            me2 = bpy.data.meshes.new("tmp")
            b2.to_mesh(me2)
            b2.free()
            bm.from_mesh(me2)
        role = re.sub(r"[^A-Za-z0-9]+", "", mat.replace("mat_", "").replace("M_", "")) or "corps"
        nom = f"Monstre_{slug}__{bone}__{role}"
        me = bpy.data.meshes.new(nom)
        bm.to_mesh(me)
        bm.free()
        o = bpy.data.objects.new(nom, me)
        bpy.context.scene.collection.objects.link(o)
        mats = ps[0].mats
        if mats:
            o.data.materials.append(mats[0])
        objets.append(o)

    total = triangles(objets)
    ratio = min(1.0, BUDGET / max(1, total))
    if ratio < 1.0:
        for o in objets:
            if triangles([o]) < 30:
                continue
            bpy.context.view_layer.objects.active = o
            mod = o.modifiers.new("decim", "DECIMATE")
            mod.ratio = max(0.08, ratio)
            bpy.ops.object.modifier_apply(modifier=mod.name)
    for o in objets:
        for pg in o.data.polygons:
            pg.use_smooth = False

    racine = bpy.data.objects.new(f"Monstre_{slug}", None)
    bpy.context.scene.collection.objects.link(racine)
    for o in objets:
        o.parent = racine
    SORTIE.mkdir(parents=True, exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    bpy.ops.export_scene.gltf(filepath=str(SORTIE / f"{slug}.glb"), export_format="GLB", use_selection=True,
                              export_yup=True, export_apply=True, export_cameras=False, export_lights=False)

    tout = np.vstack([np.array([tuple(v.co) for v in o.data.vertices]) for o in objets])
    H = float(tout[:, 2].max() - tout[:, 2].min())
    parties = {}
    for o in objets:
        _, bone, role = o.name.split("__")
        c = np.mean([tuple(v.co) for v in o.data.vertices], axis=0)
        parties.setdefault(bone, {})[role] = [round(float(x), 3) for x in c]
    info = {
        "numero": num, "id": slug, "morphotype": morpho, "hauteur": round(H, 3),
        "cap_deg": round(math.degrees(angle), 1), "triangles": triangles(objets),
        "pivots": {b: [round(float(x), 3) for x in piv[b]] for b in piv},
        "parties": parties,
        "affectation": {p.nom: p.bone for p in pieces},
    }
    (SORTIE / f"{slug}.json").write_text(json.dumps(info, ensure_ascii=False, indent=1))
    return info


def main():
    for d in sorted(SRC.iterdir()):
        if not d.is_dir() or d.name == "fiches" or not re.match(r"\d\d_", d.name):
            continue
        n = int(d.name[:2])
        if NUMEROS and n not in NUMEROS:
            continue
        try:
            r = exporter(d)
            vides = [b for b in r["pivots"] if b != "Racine" and b not in r["parties"]]
            print(f"OK {d.name} : {r['morphotype']} cap {r['cap_deg']}° {r['triangles']} tri ; sans pièce : {len(vides)} {vides[:6]}")
        except Exception as e:
            import traceback
            traceback.print_exc()
            print(f"ECHEC {d.name} : {e}")


main()
