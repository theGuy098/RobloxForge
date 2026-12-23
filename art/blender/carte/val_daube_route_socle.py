"""Socle du domaine val_daube_route (ponts, charrette) : maçonnerie appareillée, export en trois distances, manifeste.

Repère : 1 unité = 1 stud, Z haut, façade vers -Y, origine au centre de la base (z = 0). GLB : Y haut.
S'appuie sur val_daube_nature_socle / val_daube_nature_batir (importés, jamais modifiés) et sur textures.py.
"""
import json
import os
import sys

ICI = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, ICI)
import val_daube_nature_socle as S  # noqa: E402
from val_daube_nature_batir import *  # noqa: E402,F401,F403
from val_daube_nature_batir import orienter  # noqa: E402

SORTIE = os.path.join(S.ART, "export", "carte", "val_daube_route")
S.SORTIE = SORTIE          # importer() et poser() du socle lisent ce dossier
DOMAINE = "val_daube_route"
HAUTEUR_JOUEUR = 5.0


# ------------------------------------------------------------------ formes de base

def hexa(P):
    """Solide convexe à 8 sommets : 4 du bas puis 4 du haut dans le même ordre ; normales vers l'extérieur."""
    return orienter(Maille(P, [(3, 2, 1, 0), (4, 5, 6, 7), (0, 1, 5, 4), (1, 2, 6, 5), (2, 3, 7, 6), (3, 0, 4, 7)]))


def caisson(x0, x1, y0, y1, z0, z1):
    """Boîte alignée sur les axes, entre deux coins."""
    return hexa([(x0, y0, z0), (x1, y0, z0), (x1, y1, z0), (x0, y1, z0), (x0, y0, z1), (x1, y0, z1), (x1, y1, z1), (x0, y1, z1)])


def bande(x0, x1, zb0, zb1, zh0, zh1, y0, y1):
    """Tranche de masse entre x0 et x1, dessous et dessus inclinés (zb, zh à chaque bout)."""
    return hexa([(x0, y0, zb0), (x1, y0, zb1), (x1, y1, zb1), (x0, y1, zb0),
                 (x0, y0, zh0), (x1, y0, zh1), (x1, y1, zh1), (x0, y1, zh0)])


def pierre(f, s0, s1, z0, z1, e, rng, sh0=0.0, sh1=0.0, bi=0.2, j=0.07, prof=0.3, jit=0.06):
    """Pierre de parement, coussinet à bords abattus posé sur le repère f (s, d, z) ; sh0, sh1 = décalage vertical aux deux bouts."""
    q = [(s0 + j, z0 + j, sh0), (s1 - j, z0 + j, sh1), (s1 - j, z1 - j, sh1), (s0 + j, z1 - j, sh0)]
    q = [(x + rng.uniform(-jit, jit), y + rng.uniform(-jit, jit), h) for x, y, h in q]
    cs, cz = (s0 + s1) / 2, (z0 + z1) / 2
    fond = [f(x, -prof, y + h) for x, y, h in q]
    bas = [f(x, max(0.0, e - bi * 0.6), y + h) for x, y, h in q]
    ht = [f(x + (bi if x < cs else -bi), e, y + h + (bi if y < cz else -bi)) for x, y, h in q]
    F = [(8, 9, 10, 11)] + [(i, (i + 1) % 4, (i + 1) % 4 + 4, i + 4) for i in range(4)] + [(i + 4, (i + 1) % 4 + 4, (i + 1) % 4 + 8, i + 8) for i in range(4)]
    return Maille([tuple(v) for v in fond + bas + ht], F)


def rangs(ztop, zbot, rng, rang=(1.5, 2.2), fixes=()):
    """Assises de haut en bas : [(z0, z1)]. fixes = hauteurs imposées pour les premières assises (corniche, bandeau)."""
    out, z = [], ztop
    for h in fixes:
        out.append((z - h, z))
        z -= h
    while z > zbot + 0.4:
        h = rng.uniform(*rang)
        out.append((max(z - h, zbot), z))
        z -= h
    return out


def appareil(M, f, L, assises, garde, pieces, rng, long_=(2.2, 4.4), saillie=(0.06, 0.34), shift=None, zmin=0.0, k=1.0, bi=0.2):
    """Parement pierre à pierre sur le repère f (longueur L) : les assises suivent shift(s) (cisaillement parallèle au tablier)."""
    sh = shift or (lambda s: 0.0)
    for z0, z1 in assises:
        s = -rng.uniform(0, 0.6 * k)
        while s < L - 0.2:
            l = rng.uniform(*long_) * k
            a, b = max(s, 0.0), min(s + l, L)
            s += l
            if b - a < 0.45 * k:
                continue
            m = (a + b) / 2
            zc = (z0 + z1) / 2 + sh(m)
            if zc < zmin or not garde(m, zc):
                continue
            M.met(rng.choice(pieces), pierre(f, a, b, z0, z1, rng.uniform(*saillie), rng, sh(a), sh(b), bi=bi * min(1.6, k)))


def voussoirs(M, pieces, R, zc, e, a0, a1, y0, y1, n, rng, sail0=0.0, sail1=0.0, cle=1.0, cle_sail=0.0, jit=0.04):
    """Arc de claveaux en tranches : rayon intérieur R autour de (0, zc), angles a0..a1 en radians, y0..y1 ; sail = saillie des faces."""
    pts = []
    for i in range(n):
        u = a0 + (a1 - a0) * i / n + 0.0025
        v = a0 + (a1 - a0) * (i + 1) / n - 0.0025
        mil = i == n // 2
        rr = R + e * (cle if mil else rng.uniform(0.95, 1.08))
        ya = y0 - ((sail0 + (cle_sail if mil else 0) + rng.uniform(0, 0.12)) if sail0 else 0.0)
        yb = y1 + ((sail1 + (cle_sail if mil else 0) + rng.uniform(0, 0.12)) if sail1 else 0.0)
        A = [(R * math.cos(u), ya, zc + R * math.sin(u)), (R * math.cos(v), ya, zc + R * math.sin(v)),
             (rr * math.cos(v), ya, zc + rr * math.sin(v)), (rr * math.cos(u), ya, zc + rr * math.sin(u))]
        B = [(p[0], yb, p[2]) for p in A]
        P = np.array(A + B) + np.array([[rng.uniform(-jit, jit) for _ in range(3)] for _ in range(8)])
        M.met(rng.choice(pieces), hexa(P))


def chaperon(M, piece, segments, y, zfun, hbase, rng, lg=(3.0, 4.6), larg=2.5, ep=1.0, ch=0.26, usure=0.05):
    """Dalles de couronnement posées sur une pente ; segments = [(xa, xb)] de pente constante ; renvoie [(x, z)] des dalles."""
    out = []
    for xa, xb in segments:
        n = max(1, round((xb - xa) / rng.uniform(*lg)))
        cuts = [xa] + sorted(xa + (xb - xa) * (i + rng.uniform(-0.18, 0.18)) / n for i in range(1, n)) + [xb]
        th = math.atan2(zfun(xb) - zfun(xa), xb - xa)
        for u, v in zip(cuts, cuts[1:]):
            xc = (u + v) / 2
            zc = (zfun(u) + zfun(v)) / 2 + hbase + ep / 2 - 0.03
            m = boite(((v - u) / math.cos(th) - 0.08, larg * rng.uniform(0.97, 1.04), ep * rng.uniform(0.94, 1.08)), ch)
            m.bruite(usure, 1.6, rng.randrange(999), 2)
            M.met(piece, m.place((xc, y, zc), 0.0, 0.0, -th))
            out.append((xc, zc))
    return out


def pave(M, piece, segments, y0, y1, zfun, rng, rang=(1.6, 2.0), larg=(2.0, 3.0), prof=0.34, bi=0.11, k=1.0, ornieres=None):
    """Pavé de rues, un coussinet par pierre, rangées en travers de la route ; ornieres = [(y0, y1, creux)]."""
    for xa, xb in segments:
        x = xa
        while x < xb - 0.3:
            dx = rng.uniform(*rang) * k
            if xb - (x + dx) < rang[0] * k * 0.7:
                dx = xb - x
            u, v = x, x + dx
            y = y0 - rng.uniform(0, larg[0] * 0.8 * k)
            while y < y1 - 0.2:
                w = rng.uniform(*larg) * k
                a, b = max(y, y0), min(y + w, y1)
                y += w
                if b - a < 0.5 * k:
                    continue
                g = 0.05
                cr = 0.0
                for oy0, oy1, c in (ornieres or ()):
                    if oy0 <= (a + b) / 2 <= oy1:
                        cr = c
                zt = lambda xx: zfun(xx) - cr + rng.uniform(-0.04, 0.05)  # noqa: E731
                top = [(u + g + bi, a + g + bi, zt(u)), (v - g - bi, a + g + bi, zt(v)), (v - g - bi, b - g - bi, zt(v)), (u + g + bi, b - g - bi, zt(u))]
                out = [(u + g, a + g, top[0][2] - prof), (v - g, a + g, top[1][2] - prof), (v - g, b - g, top[2][2] - prof), (u + g, b - g, top[3][2] - prof)]
                M.met(piece, orienter(Maille(top + out, [(0, 1, 2, 3)] + [(i, (i + 1) % 4, 4 + (i + 1) % 4, 4 + i) for i in range(4)])))
            x += dx


# ------------------------------------------------------------------ export en trois distances

def tri_piece(M):
    return {p: sum(m.triangles() for m in l) for p, l in M.g.items()}


def exporter3(nom, construire, notes="", usage="", **extra):
    """Écrit <nom>.glb, _LOD1 (environ 30 %), _LOD2 (environ 5 %) et la fiche du manifeste. construire(lod) -> Modele."""
    os.makedirs(SORTIE, exist_ok=True)
    f = dict(nom=nom, fichier=f"{nom}.glb", lod_fichier=f"{nom}_LOD1.glb", lod2_fichier=f"{nom}_LOD2.glb")
    M0 = None
    for lod, suf in ((0, ""), (1, "_LOD1"), (2, "_LOD2")):
        S.vider()
        M = construire(lod)
        _, tri = M.objets(1.0)
        S.ecrire_glb(os.path.join(SORTIE, f"{nom}{suf}.glb"))
        tri["total"] = sum(tri.values())
        f["triangles" + suf.lower()] = tri
        if lod == 0:
            M0 = M
    a, b = M0.bornes()
    f["taille"] = [round(float(v), 1) for v in b - a]
    f["bornes"] = [[round(float(v), 2) for v in a], [round(float(v), 2) for v in b]]
    f["pieces"] = {p: dict(couleur=list(M0.mats[p][0]),
                           matiere=(S.textures.TEXTURES[M0.mats[p][2]][0] if M0.mats[p][2] else M0.mats[p][1]),
                           variante=f"RF_{M0.mats[p][2]}" if M0.mats[p][2] else None) for p in f["triangles"] if p != "total"}
    f["usage"], f["notes"] = usage, notes
    f["facade"] = "-Y (Blender) ; Roblox = (x, z, -y)"
    if M0.collisions:
        f["collisions"] = M0.collisions
    if M0.points:
        f["points"] = {k: [round(float(x), 2) for x in v] for k, v in M0.points.items()}
    f.update(M0.info)
    f.update(extra)
    t = f["triangles"]["total"]
    print(f"EXPORT {nom:22s} {t:6d} tri | LOD1 {f['triangles_lod1']['total']} ({100 * f['triangles_lod1']['total'] / t:.0f} %) | "
          f"LOD2 {f['triangles_lod2']['total']} ({100 * f['triangles_lod2']['total'] / t:.0f} %) | {f['taille']} | "
          f"{os.path.getsize(os.path.join(SORTIE, nom + '.glb')) // 1024} Ko", flush=True)
    print("   pièces", S.tri_txt(f["triangles"]), flush=True)
    ecrire_fiche(f)
    return f


def ecrire_fiche(f):
    chemin = os.path.join(SORTIE, "manifeste.json")
    d = json.load(open(chemin, encoding="utf-8")) if os.path.exists(chemin) else {}
    m = {x["nom"]: x for x in d.get("modeles", [])}
    m[f["nom"]] = f
    d = dict(domaine=DOMAINE, unite="1 unité = 1 stud, Z haut dans Blender (GLB : Y haut) ; origine au centre de la base, base à z = 0",
             repere="positions de ce fichier en repère Blender (x, y, z) ; Roblox = (x, z, -y) ; façade vers -Y (Blender)",
             champs=dict(niveau_sol="hauteur, dans le modèle, où doit tomber le sol du terrain aux extrémités (le reste est enterré)",
                         variante="MaterialVariant installée par tools/studio (textures des bâtiments, RF_<texture>)",
                         collisions="boîtes invisibles : centre, taille, quat_wxyz (repère Blender) ; `rampe_cheval` nomme celles que l'on gravit à cheval",
                         points="x, y, z en repère Blender", lod="_LOD1 environ 30 % des triangles (dès 250 studs), _LOD2 environ 5 % (dès 900 studs)"),
             modeles=[m[k] for k in sorted(m)])
    with open(chemin, "w", encoding="utf-8", newline="\n") as h:
        json.dump(d, h, ensure_ascii=False, indent=1)


def controle_local(noms=None):
    """Relit les GLB écrits : triangles, pièces, taille, base à z = 0, matériaux présents."""
    import struct
    d = json.load(open(os.path.join(SORTIE, "manifeste.json"), encoding="utf-8"))
    for fiche in d["modeles"]:
        if noms and fiche["nom"] not in noms:
            continue
        for suf in ("", "_LOD1", "_LOD2"):
            chemin = os.path.join(SORTIE, fiche["nom"] + suf + ".glb")
            if not os.path.exists(chemin):
                continue
            b = open(chemin, "rb").read()
            n = struct.unpack("<I", b[12:16])[0]
            g = json.loads(b[20:20 + n])
            mats = {m["name"] for m in g.get("materials", [])}
            manque = [p for p in fiche["pieces"] if p not in mats]
            print(f"{fiche['nom'] + suf:28s} {len(g['meshes'])} pièces, {len(b) // 1024} Ko, matériaux manquants : {manque or 'aucun'}")
