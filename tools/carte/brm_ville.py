"""Brèchemoulin sans toucher au terrain : reprend les poses de brechemoulin_ville.py (qui aplanit le sol) et assied
chaque bâtiment sur le relief figé, avec socle et marches, comme les autres villes (sol=garder).

    python3 tools/carte/brm_ville.py

Lit docs/plans_villes/brechemoulin/poses.txt. Écrit brm_poser.luau et brm_pose.json à côté, et
art/preview/carte/brm_plan.png. Rien n'est vérifié dans Studio.
"""
import json
import math
import sys

import numpy as np

import brasillon_ville as b  # terrain, classe Pose, contrôle d'une porte (lu, jamais modifié)

bm, cq, imp = b.bm, b.cq, b.imp
X0, X1, Z0, Z1 = -3160, -2720, 4800, 5240
b.X0, b.X1, b.Z0, b.Z1 = cq.X0, cq.X1, cq.Z0, cq.Z1 = X0, X1, Z0, Z1
cq.domaine_de = bm.domaine_de
b.hautes = lambda m: []
ij, cases_rect = cq.ij, cq.cases_rect
DOSSIER = bm.DOSSIER
IMAGE = imp.RACINE / "art/preview/carte/brm_plan.png"
GABARIT = b.ICI / "brm_poser.gabarit.luau"
POSTE = (-2893.0, 5051.0)  # valeur corrigée (brechemoulin.md) : à reporter dans ServicesVilleData
MEUBLES = {"coffre": bm.COFFRE[:2], "passeur": bm.PASSEUR[:2], "poste": POSTE}
EMPRISES = {"coffre": (4.0, 2.2), "passeur": (5.1, 2.3), "poste": (3.7, 2.8)}
POINTS = {n: p for n, p in (bm.HISTOIRE | bm.CORRIGE).items()
          if not (n == "Jorna" and p == bm.HISTOIRE["Jorna"]) and "fond" not in n and n != "le Dormeur"}
EN_PREMIER = ("cave_entree", "grand_moulin")
# Sur le relief naturel, le rocher à sa place d'origine laisse le couloir se boucher : glissé et remonté, le récit
# (DungeonEntrees, -2864 4992) est de nouveau atteint à pied. x, z, y.
CAVE_POSE = (-2870.4, 5008.2, 73.1)

ancienne = b.fiche


# La règle « 4 x 8 studs libres » contre le modèle lui-même refuse des porches livrés qu'on franchit pourtant à pied :
# seule la marche calculée fait foi (et les murs des voisins, tenus par l'emprise).
cq.porte_bouchee = lambda p: []


def fiche(nom):
    if nom in b.BRUT:
        return b.BRUT[nom]
    f = ancienne(nom)
    f["portes"] = [q for q in f["portes"] if q[4] < 6.0]  # portes d'étage : on y va par l'intérieur
    if f["boites"] and not f["guerre"] and nom != "cave_entree":  # le socle fait plancher sur toute l'emprise
        a, c, d, e = f["plancher"]
        f["boites"] = f["boites"] + [(np.array([(a + c) / 2, 0.0, (d + e) / 2]), np.array([c - a - 1, 0.2, e - d - 1]),
                                     np.eye(3), "bloc")]
    return f


b.fiche = fiche


def nu(p):
    """Bâtiment posé sur le terrain sans escalier ni socle calculé (décor, rocher de la cave)."""
    b.sans_acces(p)


def placer(liste, sol, occupe):
    poses, echecs, notes = [], [], []
    ordre = sorted(liste, key=lambda q: (q["nom"] not in EN_PREMIER, q["nom"] not in bm.SERVICES_PLACE))
    for q in ordre:
        nom = q["nom"]
        decor = nom.startswith(("girouette", "pile_", "bascule")) or nom == "cave_entree"
        trouve, motifs = None, {}
        for relief_max in (6.0, 10.0, 20.0):
            for dx, dz in b.decalages(0) if nom == "cave_entree" else (*b.decalages(30), *b.decalages(54, 6)):
                p = b.Pose(nom, q["x"] + dx, q["z"] + dz, q["lacet"], q["cle"], "Maisons")
                if decor:
                    if nom != "cave_entree" and occupe[cases_rect(p.emprise)].any():
                        motifs["chevauche"] = motifs.get("chevauche", 0) + 1
                        continue
                    g = sol[cases_rect(p.plancher)]
                    p.y = CAVE_POSE[2] if nom == "cave_entree" else round(float(g.min()), 1)
                    nu(p)
                    p.rang = "Decor"
                    motif = None
                else:
                    motif = b.essai_maison(p, sol, occupe, poses, relief_max)
                if not motif:
                    trouve = p
                    break
                motifs[motif] = motifs.get(motif, 0) + 1
            if trouve:
                break
        if not trouve:
            echecs.append(f"sans place : {nom} {motifs}")
            continue
        d = math.dist((trouve.x, trouve.z), (q["x"], q["z"]))
        if d > 0.1:
            notes.append(f"{nom} déplacé de {d:.0f} studs")
        if decor:
            occupe[cases_rect(trouve.emprise, 0.5)] = True
        else:
            b.inscrire(trouve, occupe)
        poses.append(trouve)
    return poses, echecs, notes


def controler(poses, sol, eau, meubles):
    fautes = []
    pris = np.zeros(sol.shape, np.int16)
    boites, murs = [], np.zeros(sol.shape, bool)
    for k, p in enumerate(poses):
        j, i = p.murs()
        autre = pris[j, i].max() if len(j) else 0
        if autre and "cave_entree" not in (p.nom, poses[autre - 1].nom):
            fautes.append(f"se traversent : {poses[autre - 1].nom} / {p.nom}")
        pris[j, i] = k + 1
        murs[j, i] = True
        if eau[cases_rect(p.emprise)].any():
            fautes.append(f"dans l'eau : {p.nom}")
        if p.rang == "Maisons":
            g = sol[cases_rect(p.plancher)]
            if (g > p.y + 0.05).any():
                fautes.append(f"enfoncé : {p.nom}")
            if p.y + max(p.f["bas"], -1.0) > float(g.min()) + 0.15 and not p.appuis:
                fautes.append(f"flotte : {p.nom}")
            voisines = [o for o in poses if o is not p and o.rang == "Maisons" and math.dist((o.x, o.z), (p.x, p.z)) < 80]
            if cq.verifier_marche(p, sol, voisines):
                fautes.append(f"porte pas atteinte à pied : {p.nom}")
            if cq.porte_bouchee(p):
                fautes.append(f"porte bouchée : {p.nom}")
        boites += p.boites_monde() + [q for q, _ in p.escaliers] + [q for q, _ in p.appuis]
    for nom, (r, _) in meubles.items():
        if murs[cases_rect(r)].any():
            fautes.append(f"meuble {nom} dans un mur")
    for nom, (x, z) in POINTS.items():
        if nom != "porte de la cave" and nom != "Jorna" and murs[cases_rect(bm.Rect(x, z, 1, 0, 1, 1))].any():
            fautes.append(f"point {nom} dans un mur")
    vu = cq.marcher3d(boites, sol, X0 + 4, X1 - 4, Z0 + 4, Z1 - 4, [bm.CARREFOUR], pas=0.75)
    # Jorna se tient devant la cave : si le rocher déplacé la prend, la place libre et atteinte la plus proche.
    x0, z0 = POINTS["Jorna"]
    for dx, dz in b.decalages(30):
        x, z = x0 + dx, z0 + dz
        if not murs[cases_rect(bm.Rect(x, z, 1, 0, 2, 2))].any() and cq.touche_point(vu, x, float(sol[ij(x, z)]), z, 1.2):
            POINTS["Jorna"] = (x, z)
            break
    buts = dict(POINTS)
    buts |= {f"porte de {p.nom} {p.cle}": a["pied"] for p in poses for a in p.acces}
    buts |= {f"devant {n}": tuple(r.c + 5 * (np.array(bm.CARREFOUR) - r.c) / np.linalg.norm(np.array(bm.CARREFOUR) - r.c))
             for n, (r, _) in meubles.items()}
    for nom, (x, z) in buts.items():
        if not cq.touche_point(vu, x, float(sol[ij(x, z)]), z, 2.4):
            fautes.append(f"pas atteint à pied depuis le carrefour : {nom} ({x:.0f}, {z:.0f})")
    return fautes


def ecrire(poses, sol, meubles):
    n3 = b.n3
    l_poses = [f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.2f} sol=garder cle={p.cle}" for p in poses]
    pieces = [(g, *q[0], *q[1], math.degrees(math.atan2(q[2][0, 2], q[2][0, 0])) % 360)
              for p in poses for q, g in [(e, "Marche") for e, _ in p.escaliers] + list(p.appuis)]
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in pieces]
    reperes = [(n, float(r.c[0]), float(sol[ij(*r.c)]), float(r.c[1]), lacet) for n, (r, lacet) in meubles.items()]
    reperes += [(n.replace(" ", "_"), x, float(sol[ij(x, z)]), z, 0) for n, (x, z) in POINTS.items()]
    l_reperes = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    axes = bm.axes()
    l_axes = [" ".join(map(str, [w, *(round(float(v)) for q in a for v in q)])) for a, w in axes.values()]
    texte = GABARIT.read_text(encoding="utf-8")
    for cle, v in (("@POSES@", l_poses), ("@TEINTES@", []), ("@TANGAGES@", []), ("@PIECES@", l_pieces),
                   ("@REPERES@", l_reperes), ("@AXES@", l_axes),
                   ("@RONDS@", [f"{bm.CARREFOUR[0]:.0f} {bm.CARREFOUR[1]:.0f} {bm.PLACE:.0f}"])):
        texte = texte.replace(cle, "\n".join(v))
    imp.ecrire(DOSSIER / "brm_poser.luau", texte)
    imp.ecrire(DOSSIER / "brm_pose.json", json.dumps({"poses": l_poses, "pieces": l_pieces, "reperes": l_reperes},
                                                     ensure_ascii=False, indent=0))
    return len(l_poses), len(l_pieces)


def dessiner(poses, sol, eau, meubles):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    f, ax = plt.subplots(figsize=(12, 12))
    ax.imshow(sol, extent=(X0, X1, Z1, Z0), cmap="YlGn_r")
    ax.contour(np.arange(X0, X1 + 1), np.arange(Z0, Z1 + 1), sol, levels=np.arange(40, 120, 4), colors="#556b2f",
               linewidths=0.4)
    if eau.any():
        ax.contourf(np.arange(X0, X1 + 1), np.arange(Z0, Z1 + 1), eau.astype(float), levels=[0.5, 2], colors=["#3070c0"])
    for a, w in bm.axes().values():
        a = np.array(a)
        ax.plot(a[:, 0], a[:, 1], color="#c9b183", lw=w * 1.4, solid_capstyle="round")
    for p in poses:
        couleur = "#7a4fa3" if p.nom in bm.SERVICES_PLACE else "#555555" if p.rang == "Decor" else "#8a3c2c"
        ax.add_patch(plt.Polygon(p.emprise.coins(), color=couleur, alpha=0.6, zorder=2))
        for q, _ in p.escaliers:
            ax.add_patch(plt.Polygon(cq.rect_boite(0, 0, 0, q).coins(), color="#00d0ff", zorder=3))
        ax.text(p.x, p.z, p.nom.replace("maison_", "").replace("_", " "), ha="center", fontsize=7, color="w", zorder=5,
                bbox=dict(boxstyle="round,pad=0.15", fc="#000000aa", lw=0))
    for n, (r, _) in meubles.items():
        ax.add_patch(plt.Polygon(r.coins(), color="#ffd400", zorder=4))
        ax.text(r.c[0], r.c[1] - 6, n, ha="center", fontsize=7, zorder=6)
    for n, (x, z) in POINTS.items():
        ax.plot(x, z, "*", color="red", ms=9, zorder=5)
        ax.text(x + 3, z + 2, n, fontsize=7, color="#a00000", zorder=6)
    ax.set_xlim(-3110, -2740)
    ax.set_ylim(5215, 4850)
    ax.set_aspect("equal")
    ax.set_title("Brèchemoulin sur le relief actuel (nord en haut). Violet : services ; bleu : marches ajoutées")
    f.savefig(IMAGE, dpi=110, bbox_inches="tight")


def main():
    sys.stdout.reconfigure(encoding="utf-8")
    sol, eau, _ = b.relever()
    liste = []
    for k, ligne in enumerate((DOSSIER / "poses.txt").read_text(encoding="utf-8").split("\n")):
        t = ligne.split()
        if t:
            x, z = CAVE_POSE[:2] if t[0] == "cave_entree" else (float(t[1]), float(t[2]))
            liste.append({"nom": t[0], "x": x, "z": z, "lacet": float(t[3]), "cle": f"brm_{k}"})
    occupe = eau.copy()
    for a, w in bm.axes().values():
        b.bande(occupe, [tuple(q) for q in a], max(w / 2 - 1.0, 3.0))
    meubles = {n: (bm.Rect(x, z, 1, 0, *EMPRISES[n]), 0.0) for n, (x, z) in MEUBLES.items()}
    for r, _ in meubles.values():
        occupe[cases_rect(r, 3)] = True
    for x, z in POINTS.values():
        b.reserver(occupe, x, z, 3)
    poses, fautes, notes = placer(liste, sol, occupe)
    fautes += controler(poses, sol, eau, meubles)
    n, m = ecrire(poses, sol, meubles)
    dessiner(poses, sol, eau, meubles)
    print(f"{n} poses sur {len(liste)} ; {m} pièces ajoutées")
    for x in notes:
        print("  note :", x)
    print("repères : " + " ; ".join(f"{k} {r.c[0]:.0f} {float(sol[ij(*r.c)]):.1f} {r.c[1]:.0f}" for k, (r, _) in meubles.items()))
    print("Jorna :", POINTS["Jorna"])
    print(f"{len(fautes)} faute(s)" + "".join("\n  " + x for x in fautes))
    return 1 if fautes else 0


if __name__ == "__main__":
    raise SystemExit(main())
