"""Kit du bestiaire, 4/6 : dépliage en un seul atlas, cuisson de la texture, export GLB (origines sur les pivots) et rig.json."""
import json
import os

import bpy
import numpy as np
from PIL import Image

import kit_matieres as mat
import kit_rendu as rendu


def vers_jeu(p):
    """Blender (avant -Y, haut Z) -> jeu (avant -Z, haut Y)."""
    return [round(float(-p[0]), 4) + 0.0, round(float(p[2]), 4) + 0.0, round(float(p[1]), 4) + 0.0]


def deplier(S, cote, dire):
    """Un îlot par plaque de faces proches (projection), tous rangés dans une image. Les faces jamais visibles sont réduites."""
    ids = np.flatnonzero(~S.est_lueur)
    cle = np.stack([S.som[ids].ravel(), np.repeat(S.art[ids], 3), np.repeat(S.piece[ids], 3)], 1)
    _, prem, inv = np.unique(cle, axis=0, return_index=True, return_inverse=True)
    X = S.P[ids].reshape(-1, 3)[prem]
    F = inv.reshape(-1, 3)
    me = bpy.data.meshes.new("depliage")
    me.from_pydata(X.tolist(), [], F.tolist())
    ob = bpy.data.objects.new("depliage", me)
    bpy.context.scene.collection.objects.link(ob)
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=np.radians(70), island_margin=0.0, area_weight=0.0, correct_aspect=True, scale_to_bounds=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    uv = np.zeros(len(me.loops) * 2, np.float32)
    me.uv_layers.active.data.foreach_get("uv", uv)
    uv = uv.reshape(-1, 3, 2).astype(float)
    assert len(uv) == len(ids), "dépliage : faces perdues"
    # îlots : faces qui partagent une arête UV
    k = np.concatenate([inv.reshape(-1, 1), np.round(uv.reshape(-1, 2) * 1e5)], 1)
    _, noeud = np.unique(k, axis=0, return_inverse=True)
    noeud = noeud.reshape(-1, 3)
    pere = np.arange(noeud.max() + 1)

    def tete(x):
        while pere[x] != x:
            pere[x] = pere[pere[x]]
            x = pere[x]
        return x
    for a, b, c in noeud.tolist():
        a = tete(a)
        pere[tete(b)] = a
        pere[tete(c)] = a
    ilot = np.array([tete(x) for x in noeud[:, 0].tolist()])
    _, ilot = np.unique(ilot, return_inverse=True)
    nb = ilot.max() + 1
    # même densité partout (studs -> uv), sauf les îlots enfouis
    a3 = np.bincount(ilot, S.aire[ids], nb)
    vue = np.bincount(ilot, S.aire[ids] * S.occ.v[ids].max(1), nb) / np.maximum(a3, 1e-12)
    e1, e2 = uv[:, 1] - uv[:, 0], uv[:, 2] - uv[:, 0]
    a2 = np.bincount(ilot, np.abs(e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2, nb)
    ech = np.sqrt(a3 / np.maximum(a2, 1e-14)) * np.where(vue < 0.04, 0.3, np.where(vue < 0.12, 0.65, 1.0))
    pts = [None] * nb
    ordre = np.argsort(ilot, kind="stable")
    paquets = np.split(ordre, np.flatnonzero(np.diff(ilot[ordre])) + 1)
    boites = np.zeros((nb, 2))
    for i, f in enumerate(paquets):
        q = uv[f].reshape(-1, 2) * ech[i]
        # rotation qui donne la plus petite boîte
        best = None
        for t in np.linspace(0, np.pi / 2, 24, endpoint=False):
            R = np.array([[np.cos(t), -np.sin(t)], [np.sin(t), np.cos(t)]])
            r = q @ R.T
            d = np.ptp(r, 0)
            if best is None or d[0] * d[1] < best[0]:
                best = (d[0] * d[1], r)
        r = best[1]
        r = r - r.min(0)
        if np.ptp(r[:, 0]) < np.ptp(r[:, 1]):                     # couché
            r = np.stack([r[:, 1], np.ptp(r[:, 0]) - r[:, 0]], 1)
        pts[i] = r
        boites[i] = r.max(0)
    marge = 3.0                                                  # texels entre deux îlots
    dens, pos = ranger(boites, pts, cote, marge)
    res = np.zeros_like(uv)
    for i, f in enumerate(paquets):
        res[f] = ((pts[i] * dens + pos[i] + marge / 2) / cote).reshape(-1, 3, 2)
    S.uv = np.zeros((len(S), 3, 2))
    S.uv[ids] = res
    e1, e2 = res[:, 1] - res[:, 0], res[:, 2] - res[:, 0]
    aire = (e1[:, 0] * e2[:, 1] - e1[:, 1] * e2[:, 0]) / 2
    d = np.sqrt(np.abs(aire) * cote ** 2 / np.maximum(S.aire[ids], 1e-12))
    vus = S.occ.v[ids].max(1) > 0.12
    ecrase = S.aire[ids][vus & (d < 0.4 * np.median(d[vus]))].sum() / S.aire[ids][vus].sum()
    bpy.data.objects.remove(ob)
    dire("ok" if ecrase < 0.01 else "ERREUR", f"dépliage : {nb} îlots, image remplie à {100 * np.abs(aire).sum():.0f} %, {dens:.0f} texels par stud, surface écrasée {100 * ecrase:.1f} %")
    return dens


def ranger(boites, pts, cote, marge):
    """Range les îlots dans le carré par leur vraie forme (masques sur une grille), du plus grand au plus petit ; cherche la plus grande densité."""
    G = 256
    pas = cote / G
    ordre = np.argsort(-(boites.max(1) + boites.min(1)))
    tris = [p.reshape(-1, 3, 2) for p in pts]

    def masque(i, d):
        w, h = np.ceil((boites[i] * d + marge) / pas).astype(int) + 0
        w, h = max(w, 1), max(h, 1)
        if w > G or h > G:
            return None
        if w <= 2 or h <= 2:
            return np.ones((h, w), bool)
        q = (tris[i] * d + marge / 2) / pas
        s = 2
        pix, _, _, _ = rendu.tramer(q * s, np.zeros(q.shape[:2]), w * s, h * s, cull=False)
        m = np.zeros(w * s * h * s, bool)
        m[pix] = True
        for a in (0, 1, 2):                                      # les arêtes comptent aussi
            for f in np.linspace(0, 1, 9):
                e = (q[:, a] * (1 - f) + q[:, (a + 1) % 3] * f) * s
                x, y = np.clip(e[:, 0].astype(int), 0, w * s - 1), np.clip(e[:, 1].astype(int), 0, h * s - 1)
                m[y * w * s + x] = True
        m = m.reshape(h, s, w, s).any((1, 3))
        g = m.copy()                                              # une case de marge à droite et en bas
        g[1:] |= m[:-1]
        g[:, 1:] |= g[:, :-1].copy()
        return g

    def essai(d):
        occ = np.zeros((G, G), bool)
        pos = np.zeros((len(pts), 2))
        depart = {}
        fo = np.fft.rfft2(occ.astype(np.float32))
        sale = 0
        petits = []
        for i in ordre:
            m = masque(i, d)
            if m is None:
                return None
            h, w = m.shape
            if h * w > 60:                                       # gros : corrélation complète
                if sale:
                    fo = np.fft.rfft2(occ.astype(np.float32))
                    sale = 0
                k = np.zeros((G, G), np.float32)
                k[:h, :w] = m
                c = np.fft.irfft2(fo * np.conj(np.fft.rfft2(k)), (G, G))[:G - h + 1, :G - w + 1]
                libres = np.flatnonzero(c.ravel() < 0.5)
                if not len(libres):
                    return None
                y, x = divmod(int(libres[0]), G - w + 1)
                occ[y:y + h, x:x + w] |= m
                sale = 1
                pos[i] = (x * pas, y * pas)
            else:
                petits.append((i, h, w, m))
        for i, h, w, m in petits:                                # petits : premier trou libre, repris où on s'était arrêté
            cle = (h, w)
            v = np.lib.stride_tricks.sliding_window_view(occ, (h, w))
            deb = depart.get(cle, 0)
            trouve = None
            for y in range(deb, v.shape[0]):
                l = ~(v[y] & m).any((1, 2))
                if l.any():
                    trouve = (y, int(np.argmax(l)))
                    break
            if trouve is None:
                return None
            y, x = trouve
            depart[cle] = y
            occ[y:y + h, x:x + w] |= m
            pos[i] = (x * pas, y * pas)
        return pos

    total = sum(np.abs((t[:, 1, 0] - t[:, 0, 0]) * (t[:, 2, 1] - t[:, 0, 1]) - (t[:, 1, 1] - t[:, 0, 1]) * (t[:, 2, 0] - t[:, 0, 0])).sum() / 2 for t in tris)
    d = cote * np.sqrt(0.80 / total)
    while True:
        p = essai(d)
        if p is not None:
            return d, p
        d *= 0.95
        assert d > 0.1, "rangement impossible"


def cuire(S, cote, dens, dire):
    """Peinture en chaque texel, puis débord des îlots (aucune couture)."""
    ss = 2
    n = cote * ss
    q = np.stack([S.uv[..., 0] * n, (1 - S.uv[..., 1]) * n], -1)
    ids = np.flatnonzero(~S.est_lueur)
    pix, tri, b, _ = rendu.tramer(q[ids], np.zeros((len(ids), 3)), n, n, cull=False)
    tri = ids[tri]
    c = np.zeros((n * n, 3))
    plein = np.zeros(n * n, bool)
    for d in range(0, len(pix), 400_000):
        s = slice(d, d + 400_000)
        c[pix[s]] = mat.peindre(S, tri[s], b[s], 1 / dens, S.occ(tri[s], b[s]))
    plein[pix] = True
    c = (c * plein[:, None]).reshape(cote, ss, cote, ss, 3).sum((1, 3))
    k = plein.reshape(cote, ss, cote, ss).sum((1, 3))
    im = c / np.maximum(k, 1)[..., None]
    ok = k > 0
    moy = im[ok].mean(0)
    for _ in range(12):
        s, w = np.zeros_like(im), np.zeros(im.shape[:2])
        for dy, dx in ((0, 1), (0, -1), (1, 0), (-1, 0), (1, 1), (1, -1), (-1, 1), (-1, -1)):
            r = np.roll(ok, (dy, dx), (0, 1))
            s += np.roll(im, (dy, dx), (0, 1)) * r[..., None]
            w += r
        neuf = ~ok & (w > 0)
        im[neuf] = s[neuf] / w[neuf][:, None]
        ok |= neuf
    im[~ok] = moy
    vals = im.reshape(-1, 3).max(1)
    dire("ok" if vals.max() < 0.99 and vals.min() > 0.03 else "ERREUR", f"texture {cote} px, valeurs {vals.min():.2f} à {vals.max():.2f} (ni noir ni blanc purs)")
    return im


def _materiau(nom, image=None, rgb=None):
    m = bpy.data.materials.new(nom)
    m.use_nodes = True
    nt = m.node_tree
    b = nt.nodes["Principled BSDF"]
    b.inputs["Roughness"].default_value = 0.9
    if image is not None:
        t = nt.nodes.new("ShaderNodeTexImage")
        t.image = image
        nt.links.new(t.outputs["Color"], b.inputs["Base Color"])
    else:
        c = (*[float(x) for x in rendu._lin(np.asarray(rgb))], 1)
        b.inputs["Base Color"].default_value = c
        b.inputs["Emission Color"].default_value = c
        b.inputs["Emission Strength"].default_value = 1.0
    m.use_backface_culling = True
    return m


def exporter(mod, S, m, squelette, pieces, cote, px, racine, dire, etape):
    dossier = os.path.join(racine, "art", "export", "bestiaire", mod.ID)
    os.makedirs(dossier, exist_ok=True)
    S.occ = rendu.Occlusion(S, 96, 256)
    etape("occlusion fine")
    dens = deplier(S, cote, dire)
    etape("dépliage")
    im = cuire(S, cote, dens, dire)
    png = os.path.join(dossier, f"{mod.ID}.png")
    rendu.image(im).save(png, optimize=True)
    S.texture = np.asarray(Image.open(png).convert("RGB"), float) / 255
    etape("cuisson")
    # objets
    img = bpy.data.images.load(png)
    img.name = mod.ID
    tex = _materiau(f"{mod.ID}_peau", img)
    parent = bpy.data.objects.new(f"Monstre_{mod.ID}", None)
    bpy.context.scene.collection.objects.link(parent)
    liste, neons = [], {}
    objets = [parent]
    for art, nom_piece in pieces:
        roles = [i for i, d in enumerate(S.mat) if d["piece"] == nom_piece]
        ids = np.flatnonzero((S.art == S.arts.index(art)) & np.isin(S.role, roles))
        lueur = nom_piece != "peau"
        X = S.P[ids].reshape(-1, 3) - np.array(m.pivots[art])
        cle = np.stack([S.som[ids].ravel(), np.repeat(S.piece[ids], 3)], 1)
        _, prem, inv = np.unique(cle, axis=0, return_index=True, return_inverse=True)
        nom = f"Monstre_{mod.ID}__{art}__{nom_piece}"
        me = bpy.data.meshes.new(nom)
        me.from_pydata(X[prem].tolist(), [], inv.reshape(-1, 3).tolist())
        me.polygons.foreach_set("use_smooth", np.ones(len(ids), bool))
        me.normals_split_custom_set(S.N[ids].reshape(-1, 3).tolist())
        uv = me.uv_layers.new(name="UVMap")
        uv.data.foreach_set("uv", (S.uv[ids] if not lueur else np.full((len(ids), 3, 2), 0.5)).ravel().astype(np.float32))
        info = {"nom": nom, "articulation": art, "role": nom_piece, "triangles": int(len(ids))}
        if art in S.cachees:
            info["cachee"] = True
        if lueur:
            rgb = S.mat[roles[0]]["rgb"]
            if nom_piece not in neons:
                neons[nom_piece] = _materiau(f"{mod.ID}_{nom_piece}", rgb=rgb)
            me.materials.append(neons[nom_piece])
            info.update(materiau="Neon", couleur=[int(round(x * 255)) for x in rgb])
        else:
            me.materials.append(tex)
            info.update(materiau="SmoothPlastic", texture=f"{mod.ID}.png")
        ob = bpy.data.objects.new(nom, me)
        ob.location = m.pivots[art]
        ob.parent = parent
        bpy.context.scene.collection.objects.link(ob)
        objets.append(ob)
        X = S.P[ids].reshape(-1, 3)
        lo, hi = X.min(0), X.max(0)
        t = hi - lo
        info["centre"] = vers_jeu((lo + hi) / 2)
        info["taille"] = [round(float(v), 4) for v in (t[0], t[2], t[1])]
        liste.append(info)
    glb = os.path.join(dossier, f"{mod.ID}.glb")
    for o in bpy.data.objects:
        o.select_set(o in objets)
    import logging
    logging.disable(logging.INFO)
    bpy.ops.export_scene.gltf(filepath=glb, export_format="GLB", use_selection=True, export_animations=False, export_yup=True, export_apply=True,
                              export_image_format="AUTO")
    par = dict(squelette)
    pivots = {n: vers_jeu(m.pivots[n]) for n in ["Racine"] + [n for n, _ in squelette]}
    rig = {
        "id": mod.ID, "morphotype": mod.MORPHOTYPE, "rang": getattr(mod, "RANG", ""), "hauteur": mod.HAUTEUR, "triangles": len(S),
        "repere": "jeu : X droite du monstre, Y haut, avant -Z, studs, origine Racine au sol. GLB : meme modele tourne de 180 degres autour de Y "
                  "(norme glTF, avant +Z). Motor6D : C0 = CFrame.new(c0), C1 = identite.",
        "articulations": [{"nom": n, "parent": par.get(n), "pivot": pivots[n],
                           "c0": [round(a - b, 4) + 0.0 for a, b in zip(pivots[n], pivots[par[n]])] if n in par else [0, 0, 0],
                           **({"cachee": True} if n in S.cachees else {})}
                          for n in ["Racine"] + [n for n, _ in squelette]],
        "pieces": liste}
    ecrire(os.path.join(dossier, "rig.json"), rig)
    ko = os.path.getsize(glb) / 1024
    dire("ok", f"{mod.ID}.glb : {len(liste)} pièces, {ko:.0f} Ko")
    np.savez_compressed(os.path.join(os.environ.get("RF_BESTIAIRE_ESSAIS") or "/tmp/claude-0/s/466780341681/scratchpad/bestiaire", mod.ID, "uv.npz"), uv=S.uv)
    verifier_glb(glb, S, m, racine, dire)


EXPRESS = False                                                   # voie rapide : pièces en DoubleSided dans Roblox, petits jours tolérés


def verifier_glb(glb, S, m, racine, dire):
    """Relit le GLB : noms, triangles, position des pivots, hauteur ; puis tools/verifier_faces.py."""
    import re
    import struct
    import subprocess
    import sys
    with open(glb, "rb") as f:
        d = f.read()
    n = struct.unpack("<I", d[12:16])[0]
    j = json.loads(d[20:20 + n])
    noeuds = [x for x in j["nodes"] if "mesh" in x]
    tris = sum(j["accessors"][p["indices"]]["count"] // 3 for x in noeuds for p in j["meshes"][x["mesh"]]["primitives"])
    mal = [x["name"] for x in noeuds if not re.fullmatch(r"Monstre_\w+?__[A-Za-z0-9]+__(peau|lueur\w*)", x["name"])]
    ecart = 0.0
    for x in noeuds:
        a = x["name"].split("__")[1]
        t = np.array(x.get("translation", [0, 0, 0]))
        p = np.array(m.pivots[a])
        ecart = max(ecart, np.abs(t - [p[0], p[2], -p[1]]).max())
    ok = tris == len(S) and not mal and ecart < 1e-3 and len(j.get("images", [])) == 1
    dire("ok" if ok else "ERREUR", f"GLB relu : {tris} triangles, noms faux {len(mal)}, écart des pivots {ecart:.4f}, images {len(j.get('images', []))}")
    r = subprocess.run(["python3", os.path.join(racine, "tools", "verifier_faces.py"), "--detail", *(["--sans-dessous", "--seuil", "3"] if EXPRESS else []), glb], capture_output=True, text=True)
    s = [l.strip() for l in r.stdout.splitlines() if "%" in l and not l.startswith("0 objet")]
    dire("ok" if r.returncode == 0 else "ERREUR", "faces : " + (" | ".join(s)[:300] or r.stderr[-300:]))


def relire(mod, S, racine, dire):
    """Pour --anim seul : texture et dépliage de la dernière cuisson, si la forme n'a pas changé."""
    f = os.path.join(os.environ.get("RF_BESTIAIRE_ESSAIS") or "/tmp/claude-0/s/466780341681/scratchpad/bestiaire", mod.ID, "uv.npz")
    png = os.path.join(racine, "art", "export", "bestiaire", mod.ID, f"{mod.ID}.png")
    S.texture = None
    if os.path.exists(f) and os.path.exists(png):
        uv = np.load(f)["uv"]
        if len(uv) == len(S):
            S.uv = uv
            S.texture = np.asarray(Image.open(png).convert("RGB"), float) / 255
            return
    dire("avis", "pas de texture à jour (forme changée ou jamais cuite) : film en peinture directe, plus lent ; lancer --texture")


def ecrire(chemin, x):
    """JSON lisible : une ligne par élément de liste ou de piste."""
    def j(v):
        return json.dumps(v, ensure_ascii=False, separators=(", ", ": "))
    with open(chemin, "w", encoding="utf-8") as f:
        f.write("{\n")
        for i, (k, v) in enumerate(x.items()):
            f.write(f" {j(k)}: ")
            if isinstance(v, list) and v and isinstance(v[0], dict):
                f.write("[\n" + ",\n".join("  " + j(e) for e in v) + "\n ]")
            else:
                f.write(j(v))
            f.write(",\n" if i < len(x) - 1 else "\n")
        f.write("}\n")
