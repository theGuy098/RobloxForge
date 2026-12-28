"""Temple-Colosse : murs, sols, plafonds, toits et collisions de toutes les salles sur trame, tirés du plan."""
from temple_colosse_archi import *  # noqa: F401,F403
import temple_colosse_plan as plan

M = plan.M


def pieces():
    for nom, mat in (("sol_demi", "Dalles"),):                 # 40 x 80, centre en (0, 0)
        k = kit(nom, "structure")
        pan(k, mat, [(-20, -40, 0), (20, -40, 0), (20, 40, 0), (-20, 40, 0)])
    k = kit("plafond_demi", "structure")
    pan(k, "Sombre", [(-20, -40, -.6), (-20, 40, -.6), (20, 40, -.6), (20, -40, -.6)])
    k.met("Claire", bloc(-20, 20, -40, -34.6, -7, 0, .5))
    k.met("Claire", bloc(-20, 20, 34.6, 40, -7, 0, .5))
    A = np.arange(32) * TAU / 32 + math.pi / 32
    e = 160 / np.maximum(np.abs(np.cos(A)), np.abs(np.sin(A)))
    e = np.minimum(e, 160 * 1.4142)

    def couronne_(r0, r1, z, haut):
        V = np.concatenate([np.stack([r * np.cos(A), r * np.sin(A), np.full(32, float(z))], 1) for r in (np.broadcast_to(r0, 32), np.broadcast_to(r1, 32))])
        F = [(q, (q + 1) % 32, (q + 1) % 32 + 32, q + 32) for q in range(32)]
        return Maille(V, [f[::-1] for f in F] if haut else F)
    # coins exacts du carré : on ajoute quatre triangles
    k = kit("sol_puits", "structure")                          # 320 x 320 percé d'un puits de rayon 58
    k.met("DallesB", couronne_(58, 98, 0, True))
    k.met("Dalles", couronne_(98, e, 0, True))
    k.met("Claire", tour([(98.4, 0), (98.4, .3), (102, .3), (102, 0)][::-1], 48))
    for q in range(16):
        k.met("Bronze", bloc(60, 95, -.5, .5, -.2, .16, .05).place(rz=q * TAU / 16))
    for n in range(24):
        a = (n + .5) * TAU / 24
        pass
    k = kit("plafond_puits", "structure")
    k.met("Sombre", couronne_(58, e, -.6, False))
    for r in (62, 98, 146):
        k.met("Claire" if r != 98 else "Bronze", tour([(r - 2.4, -.7), (r - 2.0, -4.5), (r + 2.0, -4.5), (r + 2.4, -.7)], 48))
    for q in range(16):
        k.met("Claire", bloc(60, 158, -1.6, 1.6, -3.8, -.6, .3).place(rz=(q + .5) * TAU / 16))
    coin = [(s * 160, t * 160) for s in (-1, 1) for t in (-1, 1)]
    for nom, z, haut in (("sol_puits", 0, True), ("plafond_puits", -.6, False)):
        for x, y in coin:
            a = math.atan2(y, x)
            i = int(np.argmin(np.abs(np.angle(np.exp(1j * (A - a))))))
            j = min(((i + 1) % 32, (i - 1) % 32), key=lambda q: abs(np.angle(np.exp(1j * (A[q] - a)))))
            t = [(e[q] * math.cos(A[q]), e[q] * math.sin(A[q]), z) for q in (i, j)] + [(x, y, z)]
            m = Maille(t, [(0, 1, 2)])
            n = np.cross(m.V[1] - m.V[0], m.V[2] - m.V[0])[2]
            if (n > 0) != haut:
                m.F = [(2, 1, 0)]
            bat.kits[nom].met("Dalles" if haut else "Sombre", m)
    # socle sous les murs extérieurs, perrons vers le terrain (6 de haut)
    k = kit("socle", "dehors")
    k.met("Sombre", bloc(-40, 40, -12.5, 0, -3, 3.4, .6))
    k.met("Grise", bloc(-40, 40, -11, 0, 3.2, 6.1, .6))
    for nom, l in (("perron", 54), ("perron_large", 80)):
        k = kit(nom, "dehors")
        for i in range(6):
            k.met("Claire", bloc(-l / 2, l / 2, -12 + i * 2.2 - 12, 0, i, i + 1, .15))
        if l < 80:
            for s in (-1, 1):
                k.met("Verte", bloc(s * (l / 2 + 3) - 3, s * (l / 2 + 3) + 3, -25, 0, -2, 7.6, .7))
                k.met("Bronze", tour([(2.6, 0), (3.0, .8), (3.0, 2.0), (1.6, 3.2), (.01, 3.4)], 12).place((s * (l / 2 + 3), -21, 7.6)))
        k.met("Mousse", [pierre(alea(nom + str(s)), (6, 3, 1.2), 1).place((s * l * .3, -20 + s * 3, 1.4)) for s in (-1, 1)])
        k.col_rampe((0, -25, 0), (0, 0, 6), l, 1.5)


pieces()
HAUTS = (14, 60, 100)
LARG = {"porte": 13, "grande": 25, "breche": 23}
HAUTEUR = {"porte": 30, "grande": 41, "breche": 34}


def monter():
    """Pose toutes les salles du plan."""
    cases = {}                                 # (i, j) -> [(z, h, ouvert, cle)]
    for s in plan.SALLES.values():
        i0, i1, j0, j1 = s["cases"]
        for i in range(i0, i1):
            for j in range(j0, j1):
                cases.setdefault((i, j), []).append((s["z"], s["h"], s["ouvert"], s["cle"]))
    giron = {(i, j) for i in range(-7, 7) for j in range(2, 11)}
    murs = {}

    def pan_(nom, axe, li, k, rot, z):
        x, y = ((k * M + 40, li * M) if axe == "y" else (li * M, k * M + 40))
        P(nom, x, y, z, rot)

    for s in plan.SALLES.values():
        i0, i1, j0, j1 = s["cases"]
        z, h, f = s["z"], s["h"], s["fam"]
        rng = alea("salle" + s["cle"])
        tour_ = 0
        for (axe, li, k), dedans, autre, rot in plan.bords(s):
            g = plan.OUVERTURES.get((z, axe, li, k))
            voisin = next((c for c in cases.get(autre, []) if c[0] == z), None)
            if g == "libre":
                if not voisin and z == plan.BAS:
                    pan_("perron_large", axe, li, k, (rot + 180) % 360, 0)
                continue
            # face intérieure
            if f == "ext":
                nom = f"ext_{g}" if g in ("porte", "grande") else "ext_grande" if g else f"ext_{(k + li + tour_) % 3}"
                pan_(nom, axe, li, k, rot, z)
                if h > 50:
                    pan_(f"exthaut{h - 50}", axe, li, k, rot, z + 50)
            else:
                v = s["murs"][tour_ % len(s["murs"])]
                pan_(f"par_{g or v}_{f}", axe, li, k, rot, z)
                if h > 50:
                    pan_(f"haut{h - 50}_{f}", axe, li, k, rot, z + 50)
            tour_ += 1
            hv = 0
            if voisin:
                hv = voisin[1]
                if h > hv and voisin[2]:
                    d = next(a for a in HAUTS if a >= h - hv)
                    pan_(f"exthaut{d}", axe, li, k, (rot + 180) % 360, z + h - d)
                elif h > hv + 8 and z != plan.CIT:
                    d = next(a for a in HAUTS if a >= h - hv - 8)
                    pan_(f"exthaut{d}", axe, li, k, (rot + 180) % 360, z + h - d)
            elif z != plan.CIT:                                   # face vers la jungle
                nom = f"ext_{g}" if g in ("porte", "grande") else "ext_grande" if g else f"ext_{(k * 2 + li) % 3}"
                pan_(nom, axe, li, k, (rot + 180) % 360, z)
                if h > 50:
                    pan_(f"exthaut{h - 50}", axe, li, k, (rot + 180) % 360, z + 50)
                if z == plan.BAS:
                    pan_("socle" if not g else "perron", axe, li, k, (rot + 180) % 360, 0)
                if z == plan.NOBLE:
                    pan_("exthaut14", axe, li, k, (rot + 180) % 360, z - 11)
            # parapet : au sommet, du côté le plus bas
            if z != plan.CIT and (not voisin or h > hv + 8 or (s["ouvert"] and not voisin)) or (s["ouvert"] and voisin and not voisin[2] and False):
                sommet = z + h
                if z == plan.NOBLE and dedans in giron and not s["ouvert"]:
                    pan_("exthaut14", axe, li, k, (rot + 180) % 360, sommet)
                    sommet += 14
                if not (z == plan.BAS and dedans in giron and any(c[0] == plan.NOBLE for c in cases[dedans])):
                    pan_("couronne_mur", axe, li, k, (rot + 180) % 360, sommet)
            m = murs.setdefault((axe, li, k, z), [g, h])
            m[1] = max(m[1], h)
        # sols, plafonds, toits
        for i in range(i0, i1):
            for j in range(j0, j1):
                x, y = i * M + 40, j * M + 40
                anneau = -2 <= i < 2 and 4 <= j < 8
                if (i, j) in s["trous"]:
                    P("sol_demi", x + (-20 if i < 0 else 20), y, z)
                elif not (s["anneau"] and anneau):
                    P(s["sols"][(i + 2 * j) % len(s["sols"])], x, y, z, 90 * rng.randrange(4))
                if s["ouvert"]:
                    continue
                if s["anneau_plafond"] and anneau:
                    continue
                perce = (s["cle"] == "pied" and (i, j) in ((-3, 4), (-3, 5), (2, 4), (2, 5))) or (s["cle"] in ("noire", "vannes") and (i, j) in ((-3, 6), (-3, 7), (2, 6), (2, 7)))
                if perce:
                    P("plafond_demi", x + (-20 if i < 0 else 20), y, z + h)
                elif not (s["anneau"] and anneau):
                    P(s["plafond"][(i * 2 + j) % len(s["plafond"])], x, y, z + h, 90 * rng.randrange(4))
                if z == plan.BAS and not (dedans_noble(cases, i, j)) and s["plafond"][(i * 2 + j) % len(s["plafond"])] != "plafond_troue":
                    P(f"toit_{rng.randrange(3)}", x, y, z + h + 5, 90 * rng.randrange(4))
        if s["anneau"]:
            P("sol_puits", 0, 480, z)
        if s["anneau_plafond"]:
            P("plafond_puits", 0, 480, z + h)
        if s["piliers"]:
            q = s["piliers"]
            for i in range(i0 + q, i1, q):
                for j in range(j0 + q, j1, q):
                    P(f"pilier{h}_{f if f != 'ext' else 'v'}", i * M, j * M, z)
        sol_collision(s)
        x, y = plan.centre(s["cle"])
        bat.point(s["nom"], x + (120 if s["cle"] in ("pied", "galerie") else 0), y + (30 if s["piliers"] else 0), z)
    # collisions des murs, par suites
    for cle in sorted(murs):
        axe, li, k, z = cle
        g, h = murs[cle]
        if g:
            w, t = LARG[g], HAUTEUR[g]
            for a, b, z0 in ((k * M, k * M + 40 - w, z), (k * M + 40 + w, k * M + M, z), (k * M + 40 - w, k * M + 40 + w, z + t)):
                (C(a, b, li * M - 6, li * M + 6, z0, z + h) if axe == "y" else C(li * M - 6, li * M + 6, a, b, z0, z + h))
        elif murs.get((axe, li, k - 1, z), [1, 0])[0] or murs[(axe, li, k - 1, z)][1] != h:
            n = k
            while murs.get((axe, li, n + 1, z), [1, 0]) == [None, h]:
                n += 1
            a, b = k * M, n * M + M
            (C(a, b, li * M - 6, li * M + 6, z, z + h) if axe == "y" else C(li * M - 6, li * M + 6, a, b, z, z + h))


def dedans_noble(cases, i, j):
    return any(c[0] == plan.NOBLE for c in cases[(i, j)])


def sol_collision(s):
    x0, x1, y0, y1 = plan.rectangle(s["cle"])
    z = s["z"]
    if s["cle"] == "galerie":
        C(-240, -200, 320, 480, z - 10, z), C(200, 240, 320, 480, z - 10, z)
        C(-240, -160, 480, 640, z - 10, z), C(160, 240, 480, 640, z - 10, z)
        for a, b, c, d in ((-160, 160, 320, 384), (-160, 160, 576, 640), (-160, -96, 384, 576), (96, 160, 384, 576)):
            C(a, b, c, d, z - 10, z)
        for q in range(16):
            a = q * TAU / 16
            bat.col((78 * math.cos(a), 480 + 78 * math.sin(a), z - 5), (40, 42, 10), a)
    elif s["cle"] == "pied":
        C(-160, 160, 320, 640, z - 10, z)
        C(-240, -160, 320, 480, z - 10, z), C(160, 240, 320, 480, z - 10, z)
        C(-240, -200, 480, 640, z - 10, z), C(200, 240, 480, 640, z - 10, z)
    else:
        C(x0, x1, y0, y1, z - 10, z)
