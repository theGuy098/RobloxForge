"""Val d'Aube, la route : pont_festival, pont_midi, charrette_nell (domaine val_daube_route).

    bash tools/verrou_blender.sh "<blender.exe>" -b --python art/blender/carte/val_daube_route.py -- --lot festival,midi,charrette
    ... -- --vue festival_3q,festival_joueur [--dans <dossier>] [--final]     rendus de contrôle lus depuis les GLB écrits
Les textures (RF_) sont lues dans RF_TEXTURES ou art/export/batiments/textures. Planche : val_daube_route_planche.py.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from val_daube_route_socle import *  # noqa: E402,F401,F403
import val_daube_route_socle as R  # noqa: E402

A = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
RES, ECH = ((1280, 720), 40) if "--final" in A else ((960, 540), 14)


def opt(n, d=None):
    return A[A.index(n) + 1] if n in A else d


# ------------------------------------------------------------------ lots

def lot_festival():
    import val_daube_route_festival as F
    R.exporter3("pont_festival", F.construire, usage="unique, Route du Festival (-490, 6702) ; une arche basse de 42 studs, chaussée de 20",
                notes="Pont de pierre à une arche, route le long de X (façade -Y). Niche à lanterne sur le parapet nord (+Y), face à la chaussée.")


def lot_midi():
    import val_daube_route_midi as P
    R.exporter3("pont_midi", P.construire, usage="unique, route du Midi (-3364, 6356) ; piles de pierre, tablier de bois de 42 studs, chaussée de 18",
                notes="Pont rustique : piles de pierre, poutres et tablier de bois, bacs de fleurs ; une planche neuve. Route le long de X (façade -Y).")


def lot_charrette():
    import val_daube_route_charrette as C
    C.exporter()


LOTS = {"festival": lot_festival, "midi": lot_midi, "charrette": lot_charrette}


# ------------------------------------------------------------------ rendus

def poser3(nom, p=(0, 0, 0), rz=0.0, lod=0, e=1.0):
    """Pose un GLB écrit (lod 0, 1, 2) avec les couleurs et matières du manifeste."""
    fiche = {x["nom"]: x for x in json.load(open(os.path.join(SORTIE, "manifeste.json"), encoding="utf-8"))["modeles"]}[nom]
    avant = set(bpy.data.objects)
    bpy.ops.import_scene.gltf(filepath=os.path.join(SORTIE, nom + ("", "_LOD1", "_LOD2")[lod] + ".glb"))
    bpy.context.view_layer.update()
    m = Matrix.Translation(p) @ Matrix.Rotation(rz, 4, "Z") @ Matrix.Scale(e, 4)
    importes = [o for o in bpy.data.objects if o not in avant]
    for o in importes:
        if o.type == "MESH":
            piece = o.name.split(".")[0]
            d = fiche["pieces"][piece]
            me = o.data
            me.transform(o.matrix_world)
            me.materials.clear()
            me.materials.append(S.matiere(piece, tuple(d["couleur"]), d["matiere"] if piece != "Glow" else "Neon", (d["variante"] or "")[3:] or None))
            o2 = bpy.data.objects.new(f"{nom}_{piece}", me)
            o2.matrix_world = m
            bpy.context.scene.collection.objects.link(o2)
    for o in importes:
        bpy.data.objects.remove(o)


def terrain_pont(niveau, bord, largeur_pont, eau=3.0, profondeur=8.0, pente=0.9):
    """Berges de part et d'autre d'un cours d'eau (qui coule le long de Y), et plan d'eau."""
    n = 170
    g = np.linspace(-190, 190, n)
    X, Y = np.meshgrid(g, g)
    xe = bord + np.clip(np.abs(Y) - largeur_pont, 0, None) * pente
    t = np.clip((np.abs(X) - (xe - 0.5)) / 1.6, 0, 1)
    t = t * t * (3 - 2 * t)
    Z = (eau - profondeur * 0.2) + (niveau - eau + profondeur * 0.2) * t
    Z = Z + 0.5 * bruit(np.stack([X.ravel(), Y.ravel(), 0 * X.ravel()], 1), 14, 5).reshape(X.shape) * t
    ajouter(grille_maille(np.stack([X, Y, Z], 2)), (112, 132, 72), "Grass", "gazon")
    e = np.array([[-190, -190, eau], [190, -190, eau], [190, 190, eau], [-190, 190, eau]], float)
    ajouter(Maille(e, [(0, 1, 2, 3)]), (84, 118, 122), "SmoothPlastic", None, False)


def vue_pont(nom, f, cam, cible, focale=34, joueurs=(), niveau=12.0, bord=21.0, largeur=11.5, lod=0, res=None, **k):
    S.scene_neuve()
    terrain_pont(niveau, bord, largeur)
    poser3(nom, lod=lod)
    for p in joueurs:
        joueur(p)
    rendre(f, cam, cible, focale, res or RES, ECH, **k)


def vue_festival(f, *a, **k):
    vue_pont("pont_festival", f, *a, **k)


def v_festival_3q(f):
    vue_festival(f, (-62, -78, 31), (0, 0, 14), 34, joueurs=[(-8, -2, 20)])


def v_festival_joueur(f):
    vue_festival(f, (-46, -5, 18.0), (12, 3, 22), 30, joueurs=[(-22, 2, 16.5), (-14, -3, 18.5)])


def v_festival_niche(f):
    vue_festival(f, (-7, -5, 25.2), (0.5, 10.2, 22.8), 36, joueurs=[(5, -3, 20)],
                 lampes=[((0, 10.1, 22.0), (255, 196, 120), 1800)])


def v_festival_sous(f):
    vue_festival(f, (4, -70, 5.5), (0, 0, 13), 30, joueurs=[(-12, -34, 3)])


def v_festival_dessus(f):
    vue_festival(f, (-26, -30, 60), (0, 0, 16), 34, joueurs=[(-12, 2, 17)])


def v_festival_facade(f):
    vue_festival(f, (-14, -34, 15.5), (-3, -11.5, 14.5), 36, joueurs=[(-26, -30, 11.5)])


def vue_midi(f, *a, **k):
    vue_pont("pont_midi", f, *a, niveau=11.0, largeur=10.5, **k)


def v_midi_3q(f):
    vue_midi(f, (-62, -78, 34), (0, 0, 12), 34, joueurs=[(-6, -2, 15)])


def v_midi_joueur(f):
    vue_midi(f, (-46, -4, 16.5), (10, 2, 17.5), 30, joueurs=[(-26, 2, 11.5), (-12, -3, 15.0)])


def v_midi_sous(f):
    vue_midi(f, (8, -64, 5.5), (0, 0, 11.5), 30, joueurs=[(-14, -30, 3)])


def v_midi_bacs(f):
    vue_midi(f, (-22, -32, 21), (-8, -10.5, 16.8), 36)


def v_midi_planche(f):
    vue_midi(f, (-6, -7.5, 19.5), (-1.5, 2.5, 15), 36, joueurs=[(6, 3, 15)])


def v_midi_dessus(f):
    vue_midi(f, (-30, -34, 62), (0, 0, 14), 34, joueurs=[(-12, 2, 15)])



def scene_charrette(f, cam, cible, focale=34, joueurs=(), lod=0, **k):
    S.scene_neuve()
    sol(300, texture="gazon")
    poser3("charrette_nell", lod=lod)
    poser3("charrette_nell_roue", (3.75, 0.8, 2.9), 0.0, lod)
    poser3("charrette_nell_roue", (-3.75, 0.8, 2.9), math.pi, lod)
    for p in joueurs:
        joueur(p)
    rendre(f, cam, cible, focale, RES, ECH, **k)


def v_charrette_3q(f):
    scene_charrette(f, (-24, -30, 15), (0, -2, 5), 34, joueurs=[(9, -3, 0)])


def v_charrette_arriere(f):
    scene_charrette(f, (14, 26, 9), (0, 0, 5), 34, joueurs=[(-8, 4, 0)])


def v_charrette_carotte(f):
    scene_charrette(f, (6, -22, 10), (1.5, -9, 7.5), 36)


VUES = {k[2:]: v for k, v in list(globals().items()) if k.startswith("v_") and callable(v)}


def faire_vues(noms, dossier=None):
    dossier = dossier or R.S.APERCU
    os.makedirs(dossier, exist_ok=True)
    for nom in noms:
        VUES[nom](os.path.join(dossier, f"val_daube_route_{nom}.png"))


if __name__ == "__main__":
    try:
        import val_daube_route_midi_vues  # noqa: F401  (ajoute les vues du pont de bois)
    except ModuleNotFoundError:
        pass
    if "--vue" in A:
        faire_vues(opt("--vue").split(","), opt("--dans"))
    else:
        for l in (opt("--lot").split(",") if "--lot" in A else LOTS):
            LOTS[l]()
        controle_local()
