"""Kit commun du bestiaire : construit, peint, exporte, anime, filme et contrôle un monstre décrit par `<id>.py` (mode d'emploi :
docs/monstres/kit_bestiaire.md).
    sh tools/blender/file4.sh art/blender/bestiaire/kit.py -- <id> [--apercu | --express | --texture | --anim | --tout] [options]"""
import argparse
import importlib
import json
import os
import sys
import time

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.normpath(os.path.join(ICI, "..", "..", ".."))
for d in (os.path.join(ICI, "..", "monstres_v2"), ICI):
    sys.path.insert(0, os.path.normpath(d))
import bpy  # noqa: E402
import numpy as np  # noqa: E402
from PIL import Image  # noqa: E402

import kit_rendu as rendu  # noqa: E402
import kit_sculpture as sculpture  # noqa: E402

BROUILLON = os.environ.get("RF_BESTIAIRE_ESSAIS") or "/tmp/claude-0/s/466780341681/scratchpad/bestiaire"
T0 = time.time()


class Rapport:
    def __init__(self):
        self.erreurs, self.avis = [], []

    def __call__(self, genre, texte):
        if genre == "ERREUR":
            self.erreurs.append(texte)
        elif genre == "avis":
            self.avis.append(texte)
        print(f"  [{genre}] {texte}", flush=True)


def etape(texte):
    print(f"[{time.time() - T0:5.1f} s] {texte}", flush=True)


def reference(ident):
    f = os.path.join(RACINE, "assets_src", "monstres", "bestiaire", ident, "reference.jpg")
    return Image.open(f).convert("RGB") if os.path.exists(f) else None


def controle_modele(mod, S, m, squelette, dire):
    lo, hi = S.bornes()
    n, cible = len(S), mod.TRIANGLES
    dire("ERREUR" if abs(n / cible - 1) > 0.15 else "ok", f"triangles {n} (fiche {cible}, {100 * (n / cible - 1):+.0f} %)")
    dire("ok" if abs(hi[2] - mod.HAUTEUR) < 0.01 else "ERREUR", f"hauteur {hi[2]:.2f} studs, largeur {np.ptp([lo[0], hi[0]]):.2f}, profondeur {np.ptp([lo[1], hi[1]]):.2f}")
    pieces = sorted({(S.arts[a], S.mat[r]["piece"]) for a, r in zip(S.art, S.role)})
    lim = 45 if getattr(mod, "RANG", "").lower() == "boss" else 30
    dire("ERREUR" if len(pieces) > lim else "ok", f"pièces {len(pieces)} (max {lim}), articulations {len(squelette)}")
    par_role = sorted(((int((S.role == i).sum()), r) for i, r in enumerate(S.roles)), reverse=True)
    dire("info", "triangles par couleur : " + ", ".join(f"{r} {k}" for k, r in par_role))
    par_art = sorted(((int((S.art == i).sum()), a) for i, a in enumerate(S.arts)), reverse=True)
    dire("info", "par articulation : " + ", ".join(f"{a} {k}" for k, a in par_art))
    inutiles = [r for r in mod.MATIERES if r not in S.roles]
    if inutiles:
        dire("avis", f"couleurs déclarées mais jamais posées : {', '.join(inutiles)}")
    seules = [a for a, _ in squelette if a not in S.arts]
    if seules:
        dire("avis", f"articulations sans maillage : {', '.join(seules)}")
    return pieces


def zone_tete(S, m, mod):
    z = getattr(mod, "ZONE_TETE", None)
    if z:
        return np.array(z, float).reshape(2, 3)
    arts = [i for i, a in enumerate(S.arts) if a in ("Tete", "Machoire")] or [i for i, a in enumerate(S.arts) if a == "Corps"]
    X = S.P[np.isin(S.art, arts)].reshape(-1, 3) if arts else S.P.reshape(-1, 3)
    lo, hi = np.percentile(X, 3, 0), np.percentile(X, 97, 0)
    return np.stack([lo, hi])


def planche(mod, S, m, chemin, texture=None, occ=None, taille=800, px=0.05, pose=None):
    """Référence, 3/4, face, profil, dos, dessus, tête. `texture` : image cuite ; sinon peinture directe."""
    P, N = pose if pose else (None, None)
    lac = getattr(mod, "VUE", (28, 9))
    ref = reference(mod.ID)
    omb = rendu.CarteOmbre(S.P if P is None else P, rendu.SOLEIL, 768)
    k = dict(texture=texture, occ=occ, px=px, ombre=omb, P=P, N=N)
    L = taille
    h1, h2 = int(L * 0.60), int(L * 0.36)
    g = [rendu.etiqueter(rendu.image(rendu.dessiner(S, rendu.cadrer(S, lac[0], lac[1], L // 2, h1, fov=26, marge=1.02), **k)), "RENDU")]
    lo, hi = zone_tete(S, m, mod)
    coins = np.array([[x, y, z] for x in (lo[0], hi[0]) for y in (lo[1], hi[1]) for z in (lo[2], hi[2])])
    tete = rendu.image(rendu.dessiner(S, rendu.cadrer(S, 14, 4, L // 2 if ref is None else L // 5, h1 if ref is None else h2, fov=24, marge=1.0, zone=coins), **k))
    if ref is None:
        g.append(rendu.etiqueter(tete, "TÊTE"))
    else:
        w, h = ref.size                                          # case « concept » des planches du créateur : le quart haut gauche
        c = ref.crop((int(w * 0.006), int(h * 0.14), int(w * 0.35), int(h * 0.68)))
        f = min((L // 2) / c.size[0], h1 / c.size[1])
        c = c.resize((int(c.size[0] * f), int(c.size[1] * f)), Image.LANCZOS)
        fond = Image.new("RGB", (L // 2, h1), (6, 36, 76))
        fond.paste(c, ((L // 2 - c.size[0]) // 2, (h1 - c.size[1]) // 2))
        g.insert(0, rendu.etiqueter(fond, "RÉFÉRENCE"))
    vues = [("FACE", 0, 3), ("PROFIL", 90, 3), ("DOS", 180, 3), ("DESSUS", 0, 89.9)]
    lw = L // (5 if ref is not None else 4)
    bas = [rendu.etiqueter(rendu.image(rendu.dessiner(S, rendu.cadrer(S, a, e, lw, h2, marge=1.08), **k)), n, 12) for n, a, e in vues]
    if ref is not None:
        bas.append(rendu.etiqueter(tete, "TÊTE", 12))
    im = Image.new("RGB", (L, h1 + h2), (20, 26, 34))
    for i, x in enumerate(g):
        im.paste(x, (i * (L // 2), 0))
    for i, x in enumerate(bas):
        im.paste(x, (i * lw, h1))
    os.makedirs(os.path.dirname(chemin), exist_ok=True)
    im.save(chemin)
    etape(f"planche : {chemin}")


def vues_libres(mod, S, liste, chemin, occ, px, taille, texture=None):
    """--vues "28,9 0,3,Tete" : lacet,tangage[,articulation à cadrer]."""
    ims = []
    omb = rendu.CarteOmbre(S.P, rendu.SOLEIL, 768)
    for v in liste.split():
        q = v.split(",")
        zone = None
        if len(q) > 2:
            zone = S.P[np.isin(S.art, [S.arts.index(a) for a in q[2].split("+")])]
        cam = rendu.cadrer(S, float(q[0]), float(q[1]), taille, taille, fov=24, marge=1.0, zone=zone)
        ims.append(rendu.etiqueter(rendu.image(rendu.dessiner(S, cam, occ=occ, px=px, ombre=omb, texture=texture)), v, 12))
    im = Image.new("RGB", (taille * len(ims), taille))
    for i, x in enumerate(ims):
        im.paste(x, (i * taille, 0))
    im.save(chemin)
    etape(f"vues : {chemin}")


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else sys.argv[1:]
    ap = argparse.ArgumentParser()
    ap.add_argument("id")
    ap.add_argument("--apercu", action="store_true", help="forme et peinture directe, sans texture ni export (défaut)")
    ap.add_argument("--texture", action="store_true", help="dépliage, cuisson, GLB, rig.json, planche")
    ap.add_argument("--anim", action="store_true", help="animations, effets, film (sur le modèle déjà cuit s'il existe)")
    ap.add_argument("--express", action="store_true", help="voie rapide : --texture, effets du thème, jeu.json et planche des poses du jeu (sans animation à la main)")
    ap.add_argument("--tout", action="store_true", help="tout, avec tous les contrôles")
    ap.add_argument("--vues", help="aperçu : vues au choix « lacet,tangage[,Art+Art] ... »")
    ap.add_argument("--px", type=int, default=0, help="taille des images d'essai")
    ap.add_argument("--uni", action="store_true", help="aperçu en gris, pour juger la forme")
    ap.add_argument("--seulement", help="--anim : ne filme que ces animations (a,b)")
    ap.add_argument("--images", type=int, default=0, help="--anim : planche de n images par animation au lieu du film")
    o = ap.parse_args(argv)
    o.texture = o.texture or o.express
    if not (o.texture or o.anim or o.tout):
        o.apercu = True
    dire = Rapport()
    bpy.ops.wm.read_factory_settings(use_empty=True)
    mod = importlib.import_module(o.id)
    assert mod.ID == o.id, f"ID = {mod.ID!r} dans {o.id}.py"
    morphos = json.load(open(os.path.join(RACINE, "tools", "monstres", "squelettes.json"), encoding="utf-8"))
    etape(f"{o.id} : construction")
    m, S, squelette, msg = sculpture.construire(mod, morphos)
    for g, t in msg:
        dire(g, t)
    pieces = controle_modele(mod, S, m, squelette, dire)
    essais = os.path.join(BROUILLON, o.id)
    os.makedirs(essais, exist_ok=True)
    cote_tex = 1024 if str(getattr(mod, "RANG", "")).lower() in ("elite", "élite", "legendaire", "légendaire", "boss") else 512
    px = float(np.sqrt(S.aire[~S.est_lueur].sum() / (0.55 * cote_tex ** 2)))
    if o.apercu:
        occ = rendu.Occlusion(S, 40, 192)
        etape("occlusion")
        if o.uni:
            for d in S.mat:
                d.update(rgb=np.array([0.62, 0.62, 0.64]), matiere="uni", force=0, variation=0)
                d.pop("hex2", None)
        if o.vues:
            vues_libres(mod, S, o.vues, os.path.join(essais, "vues.png"), occ, px, o.px or 400)
        else:
            planche(mod, S, m, os.path.join(essais, "apercu.png"), occ=occ, taille=o.px or 800, px=px)
    if o.texture or o.tout:
        import kit_export
        kit_export.EXPRESS = o.express
        kit_export.exporter(mod, S, m, squelette, pieces, cote_tex, px, RACINE, dire, etape)
        planche(mod, S, m, os.path.join(RACINE, "art", "preview", "bestiaire", f"{o.id}.png"), texture=S.texture)
        if o.vues:
            vues_libres(mod, S, o.vues, os.path.join(essais, "vues.png"), None, px, o.px or 400, texture=S.texture)
    if o.express:
        import kit_express
        kit_express.livrer(mod, S, m, squelette, RACINE, essais, dire)
    if o.anim or o.tout:
        import kit_anim
        import kit_effets
        if getattr(S, "texture", None) is None:
            import kit_export
            kit_export.relire(mod, S, RACINE, dire)
        A = kit_anim.preparer(mod, S, m, squelette, dire)
        kit_anim.exporter(mod, A, RACINE, dire, etape)
        E = kit_effets.preparer(mod, A, squelette, RACINE, dire)
        kit_anim.filmer(mod, S, A, E, RACINE, essais, o, dire, etape)
    print(f"== {o.id} : {len(dire.erreurs)} erreur(s), {len(dire.avis)} avis, {time.time() - T0:.0f} s", flush=True)
    for e in dire.erreurs:
        print("   À CORRIGER :", e)
    return 1 if dire.erreurs and (o.tout or o.texture or o.anim) else 0


if __name__ == "__main__":
    sys.exit(main())
