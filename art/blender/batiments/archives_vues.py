"""Archives Ensablées : points de vue et réglages des rendus."""
import os

import archives_base as B
from archives_base import bat, bpy, plan

Z = plan.Z
# nom : (caméra, cible, salles construites, options)
VUES = {
    "porte_midi": ((-26, -1232, 13), (10, -1080, 21), ["porte_midi", "escalier_ombre"], dict(focale=17, perso=[(8, -1196, 0, 12)])),
    "escalier_ombre": ((-34, -1062, 22), (22, -900, -44), ["porte_midi", "escalier_ombre", "vestibule"], dict(focale=17, perso=[(-14, -1036, -2, -8), (10, -960, -44, -8)])),
    "vestibule": ((-60, -815, Z[1] + 13), (20, -600, Z[1] + 34), ["vestibule"], dict(focale=17, perso=[(-36, -770, Z[1], -16)])),
    "vestibule_coupole": ((130, -720, Z[1] + 8), (-20, -610, Z[1] + 78), ["vestibule"], dict(focale=15, perso=[(104, -704, Z[1], 60)])),
    "premier_grain": ((-14, -424, Z[1] + 8), (6, -260, Z[1] + 16), ["premier_grain", "puits"], dict(focale=18, perso=[(4, -396, Z[1], 0)])),
    "puits_arrivee": ((-40, -262, Z[1] + 15), (30, 60, Z[1] - 60), ["puits"], dict(focale=15, perso=[(-22, -243, Z[1], 10)])),
    "puits_haut": ((-60, -230, Z[1] + 9), (30, 60, 110), ["puits"], dict(focale=16)),
    "puits_fond": ((150, -170, Z[4] + 7), (-20, 30, Z[4] + 130), ["puits"], dict(focale=16, perso=[(130, -150, Z[4], 30)])),
    "copistes": ((-60, -590, Z[2] + 13), (60, -400, Z[2] + 24), ["copistes"], dict(focale=17, perso=[(-24, -550, Z[2], -20)])),
    "boss": (None, None, ["dernier_rayon"], dict(focale=16, centre="dernier_rayon", c=(-34, -196, 30), t=(0, 140, 34), p=[(-30, -170, 0, 10)])),
    "tribune": (None, None, ["tribune", "dernier_rayon"], dict(focale=15, centre="tribune", c=(-70, -66, 30), t=(18, 46, 22), p=[(-20, -10, 0, 20)])),
    "lampes": (None, None, ["lampes"], dict(focale=15, centre="lampes", c=(-98, -100, 40), t=(14, 22, 14), p=[(-30, -40, 0, -35)])),
    "exterieur": ((-1250, -2050, 640), (0, -150, 40), ["tout"], dict(focale=30, dehors=True, sol=True)),
    "entree": ((-70, -1520, 16), (0, -1150, 110), ["tout"], dict(focale=22, dehors=True, sol=True, perso=[(-8, -1330, 0, 0)])),
    "puits_coupe": ((0, -20, 1500), (0, 0, -200), ["puits"], dict(ortho=620)),
}


def _sable():
    """Nappe de sable d'aperçu (le terrain est fait dans Studio)."""
    if "sable_apercu" not in bpy.data.objects:
        me = bpy.data.meshes.new("sable_apercu")
        me.from_pydata([(-6000, -6000, -1.5), (6000, -6000, -1.5), (6000, 6000, -1.5), (-6000, 6000, -1.5)], [], [(0, 1, 2, 3)])
        me.materials.append(bat._materiau_blender("Sable"))
        bpy.context.scene.collection.objects.link(bpy.data.objects.new("sable_apercu", me))


def planche():
    """Une vignette par lieu, tout le bâtiment construit : sert à repérer le vide, le flottant, le cassé."""
    dossier = os.path.join(os.environ.get("ESSAIS", "/tmp/claude-0/s/466780341681/scratchpad/archives"), "planche")
    B.ciel((0.74, 0.62, 0.72))
    bpy.context.scene.render.use_persistent_data = True
    bat.apercu, final = dossier, bat.apercu
    choix = os.environ.get("PLANCHE_SALLES")
    for s in plan.SALLES:
        if choix and s not in choix.split(","):
            continue
        x0, y0, x1, y1 = plan.rect(s)
        z, H = plan.sol(s), plan.haut(s)
        cx, cy, W, L = (x0 + x1) / 2, (y0 + y1) / 2, (x1 - x0) / 2, (y1 - y0) / 2
        if s in plan.ESCALIERS:
            sens, a, b = plan.ESCALIERS[s]
            g = -1 if sens == "S" else 1
            zh = max(plan.Z[a], plan.Z[b])
            cam = (cx - 70, y1 - 12, zh + 40) if plan.Z[a] > plan.Z[b] else (cx - 70, y0 + 12, zh + 40)
            cib = (cx + 20, cy, (plan.Z[a] + plan.Z[b]) / 2)
        else:
            cam = (cx - W * .82, cy - L * .86, z + min(H * .6, float(os.environ.get("HAUT_CAM", 56))))
            cib = (cx + W * .2, cy + L * .25, z + min(H * .18, 22))
        bat.rendre(s + ".png", cam, cib, focale=14, res=(400, 250), samples=4, ambiance=.3, soleil=1.6, lumieres=40)
    bat.apercu = final


def rendre(noms):
    dossier = os.environ.get("ESSAIS", "/tmp/claude-0/s/466780341681/scratchpad/archives")
    final = bat.apercu
    for v in noms:
        wip = v.startswith("fin:")
        nom = v.split(":")[-1]
        cam, cible, _, opt = VUES[nom]
        opt = dict(opt)
        if "centre" in opt:
            cx, cy = plan.centre(opt.get("centre"))
            z = plan.sol(opt.pop("centre"))
            c, t = opt.pop("c"), opt.pop("t")
            cam, cible = (cx + c[0], cy + c[1], z + c[2]), (cx + t[0], cy + t[1], z + t[2])
            opt["perso"] = [(cx + a, cy + b, z + h, r) for a, b, h, r in opt.pop("p", ())]
        dehors = opt.pop("dehors", False)
        B.ciel(opt.pop("ciel", (0.55, 0.68, 0.9) if dehors else (0.74, 0.62, 0.72)))
        amb = opt.pop("ambiance", .7 if dehors else .15)
        res = opt.pop("res", (960, 540) if wip else (800, 450))
        ech = opt.pop("samples", 14 if wip else 8)
        nl = opt.pop("lumieres", 60)
        if opt.pop("sol", False):
            _sable()
        for p in opt.pop("perso", ()):
            B.perso(*p)
        bat.apercu = final if wip else dossier
        bat.rendre(nom + ".png", cam, cible, res=res, samples=ech, ambiance=amb, lumieres=nl, soleil=opt.pop("soleil", 3.0 if dehors else 1.6), **opt)
    bat.apercu = final
