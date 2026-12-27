"""Archives Ensablées : le mobilier de chaque lieu. q = Lieu (repère au centre de la salle)."""
import math

from archives_meubles import salle, P, bat, plan, RP

LP, SEC = ("lampe_pied",), 9
BAN = [("tenture", 30, 12, "TissuBleu"), ("tenture", 30, 12, "TissuRouge")]


# ===== chemin de l'histoire ================================================
@salle("porte_midi")
def _(q):
    for x in (-52, 52):
        q.p("compteur", "leve", x=x, y=q.L - 24, e=1.9, r=16)
    for x in (-24, 24):
        q.p("lampe_pied", x=x * 1.25, y=18, r=5)
        q.p("lampe_pied", x=x * 1.25, y=-34, r=5)
    q.coins(52, 24, "SE SO NE").dune("O", 0, 20, 46, 1).dune("E", 10, 13, 34)
    q.cascade(-128, -20, 4, (30, 13, 1))
    q.p("tas", 26, 5, 0, x=34, y=-62)
    q.p("sablier", 28, 0, x=104, y=34, r=12).p("banc", x=70, y=44, r=8).p("banc", x=-70, y=44, r=8)
    for s in (-1, 1):                       # allée de sabliers arrêtés
        q.p("socle", 12, 4, x=30 * s, y=-8, r=8).p("sablier", 24, 2, x=30 * s, y=-8, z=4)
        q.p("stele", 26, x=88 * s, y=-44, rot=-60 * s, r=9)
    q.p("tapis", 60, 18, "TapisR", x=92, y=4).p("coussins", 0, x=92, y=4, r=8).p("bat_dromadaire", x=140, y=-20, rot=40, r=7)
    q.semer([("jarres", 2), ("gravats", 0), ("ballots", 1), ("rouleaux_tombes", 0), ("coffre", 1), ("bat_dromadaire",)], 11, 10)
    q.pilastres(BAN, 44).lustres([(-60, -10), (60, -10)], 14, 20)
    q.point(0, 0)


@salle("escalier_ombre")
def _(q):
    zh = plan.Z[0]
    for x in (-88, 88):
        P("chute", 74, 4, x=q.cx + x, y=q.cy - 20, z=-18)
        P("chute", 100, 3, x=q.cx + x * .95, y=q.cy + 44, z=-52)
        P("compteur", "tablette", x=q.cx + x * .82, y=q.cy - 104, z=zh, rot=-20 if x > 0 else 20, e=1.4)
        P("lampe_pied", x=q.cx + x * .78, y=q.cy + 100, z=q.z)
        P("lampe_pied", x=q.cx + x * .73, y=q.cy - 82, z=zh)
        P("jarres", 1, x=q.cx + x * 1.1, y=q.cy + 104, z=q.z, rot=x)
        for i, (y, z) in enumerate(((-60, -8), (0, -38), (52, -66))):
            P("lampe_pied", x=q.cx + x * .75, y=q.cy + y, z=z - 1)
        P("tenture", 60, 16, "TissuBleu", x=q.cx + (112 if x > 0 else -112), y=q.cy - 40, z=50, rot=-90 if x > 0 else 90)
        P("tenture", 60, 16, "TissuRouge", x=q.cx + (112 if x > 0 else -112), y=q.cy + 40, z=26, rot=-90 if x > 0 else 90)
    P("rayon", 130, 20, x=q.cx, y=q.cy, z=-42)
    P("gravats", 0, x=q.cx + 76, y=q.cy + 14, z=-44, rot=40)


@salle("vestibule")
def _(q):
    q.p("rosace", 150, 0).p("gnomon", e=1.5, r=0).p("astrolabe", 52, z=92)
    q.pris += [(0, y, 24) for y in (-30, 0, 24)]
    for i in range(12):                     # douze piliers portent la coupole, une heure chacun
        a = math.radians(15 + 30 * i)
        q.p("colonne", 60, "g", x=164 * math.cos(a), y=164 * math.sin(a), rot=math.degrees(a), r=12)
    for i in range(12):
        a = math.radians(30 * i)
        if i % 3 == 0:                      # les quatre allées restent ouvertes
            continue
        q.p("stele", 34, x=118 * math.cos(a), y=118 * math.sin(a), rot=math.degrees(a) - 90, r=9)
        q.p("lampes_gardiens", x=140 * math.cos(a), y=140 * math.sin(a), rot=math.degrees(a) - 90, r=0) if i in (1, 5, 8, 10) else None
    for i in range(8):
        a = math.radians(45 * i + 22.5)
        q.p("lampe_pied", x=88 * math.cos(a), y=88 * math.sin(a), r=4)
        q.p("banc", x=74 * math.cos(a), y=74 * math.sin(a), rot=math.degrees(a) - 90, r=7)
    for x, y, rot in ((-172, -172, 135), (172, -172, -135), (172, 172, -45)):
        q.p("socle", 16, 5, x=x, y=y, rot=rot, r=12).p("compteur", "leve", x=x, y=y, z=5, rot=rot, e=2.0)
    q.coins(70, 30, "NO").cascade(-120, 122, 5, (40, 14, 1)).dune("O", 80, 14, 30, 1)
    q.p("gravats", 0, x=-96, y=88, r=10).p("colonne_tombee", 60, x=-150, y=60, rot=-20, r=0, e=.7)
    q.tour([("jarres", 0), ("pile_tablettes", 0), ("ballots", 0), ("coffre", 0)], 80, 8, 9)
    q.semer([("rouleaux_tombes", 0), ("jarres", 0), ("pile_tablettes", 0), ("gravats", 0), ("pupitre", 0)], 12, 9)
    q.pilastres(BAN, 44)
    q.point(0, -150)


@salle("loge")
def _(q):
    q.p("tapis", 30, 18, "TapisR", x=-26, y=-34, r=0).p("feu_repos", x=-26, y=-34, r=16)
    q.p("coussins", 0, x=-26, y=-56, r=8).p("coussins", 1, x=-50, y=-34, r=8).p("coussins", 0, x=-26, y=-10, r=8)
    q.mur("lit", 0, c="O", t=60, d=6, r=9, drot=90).mur("lit", 1, c="O", t=88, d=6, r=9, drot=90)
    q.mur("tableau_cles", c="N", t=30, d=2, r=11).mur("table_longue", c="N", t=-20, d=8, r=11)
    q.mur("echelle", 40, c="S", t=40, d=12, r=6).mur("casier_graines", 0, c="E", t=78, d=5, r=13)
    q.p("lampe_pied", x=30, y=50, r=5).p("lampe_pied", x=-60, y=-100, r=5)
    q.tour([("coffre", 1), ("ballots", 0), ("jarres", 1), ("coffre", 0)], 40, 6, 9)
    q.semer([("jarres", 0), ("banc",), ("sablier", 16, 1), ("ballots", 2)], 5, 9)
    q.lustres([(0, 20)])
    q.point(20, 0)


@salle("gourdes")
def _(q):
    q.p("bassin", 24, 1, x=14, y=-30, r=30).p("compteur", "bas", x=14, y=-30, z=.4, e=1.0)
    q.p("tente", 1, x=30, y=70, rot=0, r=20).p("ballots", 0, x=52, y=94, r=8).p("tapis", 30, 18, "TapisR", x=26, y=46)
    q.p("table_longue", x=26, y=48, r=11)
    for t in (-90, -60):
        q.mur("porte_gourdes", c="E", t=t, d=6, r=10)
    q.mur("porte_gourdes", c="N", t=-30, d=6, r=10)
    q.p("lampe_pied", x=-30, y=40, r=5).p("lampe_pied", x=52, y=8, r=5).p("lampe_pied", x=-34, y=-90, r=5)
    q.tour([("jarres", 0), ("jarres", 1), ("ballots", 1), ("banc",)], 40, 7, 9)
    q.semer([("jarres", 1), ("bat_dromadaire",), ("coffre", 1)], 5, 9)
    q.point(-20, 20)


@salle("premier_grain")
def _(q):
    for i, y in enumerate((-52, 0, 52)):
        for s in (-1, 1):
            q.p("sablier", 28, 0 if i % 2 else 2, x=s * 46, y=y, r=11).p("socle", 12, 4, x=s * 84, y=y, r=9).p("sablier", 16, 1, x=s * 84, y=y, z=4)
    q.p("tapis", 60, 18, "TapisB", y=-20, rot=90).p("tapis", 30, 18, "TapisB", y=44, rot=90)
    q.p("lampe_pied", x=26, y=26, r=4).p("lampe_pied", x=-26, y=26, r=4).p("lampe_pied", x=26, y=-26, r=4).p("lampe_pied", x=-26, y=-26, r=4)
    q.coins(36, 18, "NO SE").cascade(100, 30, 3, (20, 8, 0))
    q.tour([("jarres", 0), ("banc",)], 40, 6, 9).pilastres(BAN[1:], 44)
    q.semer([("pile_tablettes", 0), ("rouleaux_tombes", 0)], 4, 9)
    q.point(0, 0)


@salle("puits")
def _(q):
    for n in (1, 2, 3):
        z = plan.Z[n]
        for i in range(24):
            a = 15 * i + 7.5 * 0
            if i % 6 == 0:
                continue
            ra = math.radians(a)
            t = ("banc", "pile_tablettes", None, "jarres", "rouleaux_tombes", None)[(i + n) % 6]
            if t:
                P(t, *(() if t == "banc" else (0,)), x=(RP - 13) * math.cos(ra), y=(RP - 13) * math.sin(ra), z=z, rot=a - 90)
        for a in (37.5, 142.5, 217.5, 322.5):
            ra = math.radians(a)
            P("lampe_pied", x=(RP - 22) * math.cos(ra), y=(RP - 22) * math.sin(ra), z=z)
    for i in range(12):
        a = 30 * i + 15
        q.p("lampes_gardiens" if i % 4 == 1 else "stele", *(() if i % 4 == 1 else (26,)), x=206 * math.cos(math.radians(a)), y=206 * math.sin(math.radians(a)), rot=a - 90)
    for i in range(6):
        a = math.radians(60 * i + 30)
        q.p("lampe_pied", x=120 * math.cos(a), y=120 * math.sin(a))
        q.p("coquille", i % 2, x=96 * math.cos(a + .5), y=96 * math.sin(a + .5), rot=70 * i)
    for i, a in enumerate((20, 70, 110, 160, 200, 250, 290, 340)):
        ra = math.radians(a)
        q.p("dune_mur", 14, 30, i % 2, x=(RP - 4) * math.cos(ra), y=(RP - 4) * math.sin(ra), rot=a - 90)
        q.p(("gravats", "jarres", "pile_tablettes", "rouleaux_tombes")[i % 4], 0, x=170 * math.cos(ra), y=170 * math.sin(ra), rot=a * 2)
    for a in (55, 235):
        ra = math.radians(a)
        q.p("chute", 364, 5, x=226 * math.cos(ra), y=226 * math.sin(ra)).p("tas", 34, 14, 1, x=226 * math.cos(ra), y=226 * math.sin(ra))


@salle("copistes")
def _(q):
    for i in range(10):
        for j in range(5):
            x, y = -178 + 39.5 * i, -92 + 40 * j
            if abs(x) < 26 or not q.libre(x, y, 7):
                continue
            q.p("pupitre", (0, 2, 0, 2, 0, 1, 2)[(i * 3 + j) % 7], x=x, y=y, rot=0 if j else 0, r=8)
    for s in (-1, 1):
        for y in (-104, -36, 104):
            q.p("ilot", 40, 56, 0 if y < 0 else 2, x=s * 236, y=y, rot=90, r=0)
            q.p("echelle", 40, x=s * 216, y=y + 8, rot=-90 if s > 0 else 90)
            q.pris.append((s * 236, y, 34))
        q.p("table_longue", x=s * 100, y=q.L - 24, r=11)
    q.p("tapis", 60, 18, "TapisB", y=-60, rot=90).p("tapis", 60, 18, "TapisB", y=40, rot=90)
    q.lustres([(-118, -40), (118, -40), (-118, 60), (118, 60), (0, 0)], 14, 30)
    for x in (-24, 24):
        for y in (-70, 10, 80):
            q.p("lampe_pied", x=x, y=y, r=4)
    q.cascade(200, 40, 3, (22, 9, 0))
    q.tour([("pile_tablettes", 0), ("jarres", 0), ("rouleaux_tombes", 0), ("coffre", 1)], 40, 6, 9)
    q.semer([("rouleaux_tombes", 0), ("pile_tablettes", 0)], 10, 8)
    q.pilastres(BAN, 60, 2, 2)
    q.point(0, 0)


@salle("eau_comptee")
def _(q):
    q.p("plan_relief", r=0)
    for x in range(-90, 91, 30):
        for y in (-40, 0, 40):
            q.pris.append((x, y, 24))
    q.p("passerelle_vue", 80, y=-74, rot=180 * 0).p("passerelle_vue", 80, y=74, rot=180)
    q.pris += [(-30, -74, 10), (30, -74, 10), (-30, 74, 10), (30, 74, 10)]
    for x, y in ((-206, -128), (206, -128), (-206, 128)):
        q.p("bassin", 24, 1, x=x, y=y, r=32).p("regle_eau", 40, x=x, y=y, z=.4, e=.6)
    q.p("bassin", 24, 0, x=206, y=140, r=32)
    q.lustres([(-70, 0), (70, 0)], 14, 30)
    q.anneau([LP], 10, 140, 18, r=4)
    for s in (-1, 1):
        q.p("compteur", "tablette", x=s * 146, y=6, rot=-90 * s, e=1.6, r=11)
    q.tour([("table_longue",), ("jarres", 0), ("banc",), ("casier_verre", 0), ("pile_tablettes", 0)], 80, 7, 13)
    q.semer([("rouleaux_tombes", 0), ("jarres", 1), ("pile_tablettes", 0), ("stele", 22)], 10, 10)
    q.pilastres(BAN[:1], 60, 2, 2)
    q.point(0, -120)


@salle("reflux")
def _(q):
    for i, (y, z) in enumerate(((110, 0), (62, -8), (14, -34), (-34, -60), (-82, -88))):
        for s in (-1, 1):
            if (i + (s > 0)) % 2:
                P("lampe_pied", x=q.cx + 70 * s, y=q.cy + y, z=plan.Z[2] + z - (1 if i else 0))
            else:
                P("jarres", 2, x=q.cx + 76 * s, y=q.cy + y, z=plan.Z[2] + z - (1 if i else 0), rot=40 * i)
    P("barque", 0, x=q.cx - 92, y=q.cy + 6, z=plan.Z[2] - 34, rot=78)
    P("barque", 1, x=q.cx + 88, y=q.cy - 52, z=plan.Z[2] - 66, rot=100)
    for x, y, h in ((-104, 50, 80), (104, -20, 130)):
        P("chute", h, 5, x=q.cx + x, y=q.cy + y, z=q.z + 216 - h - 2)
    P("regle_eau", 60, x=q.cx + 104, y=q.cy - 100, z=q.z, e=1.4)
    P("regle_eau", 60, x=q.cx - 104, y=q.cy - 104, z=q.z, e=1.4)
    P("rayon", 200, 20, x=q.cx, y=q.cy, z=q.z + 50)


@salle("promesses")
def _(q):
    q.p("metier_promesses", r=44).p("rosace", 60, 0)
    for s in (-1, 1):
        for i, y in enumerate((-90, -45, 0, 45, 90)):
            q.p("contrats", x=s * 150, y=y, rot=90 * s, r=0)
            q.pris.append((s * 150, y, 14))
        q.p("compteur", "leve", x=s * 92, y=100, rot=-30 * s, e=1.7, r=12).p("compteur", "leve", x=s * 92, y=-100, rot=180 + 30 * s, e=1.7, r=12)
    q.anneau([("banc",), LP], 12, 66, 15, r=6)
    q.lustres([(-200, 0), (200, 0)], 14, 30)
    q.cascade(-232, 118, 4, (30, 13, 1)).cascade(236, -110, 3, (22, 9, 0))
    q.tour([("stele", 22), ("pile_tablettes", 0), ("table_longue",), ("jarres", 0)], 80, 8, 12)
    q.semer([("rouleaux_tombes", 0), ("coffre", 0), ("pile_tablettes", 0), ("stele", 22), ("gravats", 0)], 14, 10)
    q.point(0, -100)


@salle("nef_penchee")
def _(q):
    for i, y in enumerate((-124, -58, 8, 74, 138)):
        for s in (-1, 1):
            if (i, s) in ((1, 1), (3, -1)):
                continue
            q.p("ilot_penche", 80, 56, x=s * 58, y=y + 6 * s, rot=90 * s)
            q.pris.append((s * 40, y, 32))
    q.p("ilot", 72, 56, 0, x=66, y=-58, rot=90, r=30).p("ilot", 72, 56, 1, x=-66, y=74, rot=90, r=30)
    for s in (-1, 1):
        for y in (-120, 0, 100):
            q.p("ilot", 72, 56, 2, x=s * 132, y=y, rot=90)
            q.pris += [(s * 132, y + d, 13) for d in (-20, 0, 20)]
    q.p("echelle", 40, x=112, y=-52, rot=60).p("echelle", 40, x=-104, y=60, rot=-100)
    for y in (-92, -24, 40, 108):
        q.p("lampe_pied", x=19 if y % 3 else -19, y=y, r=4)
    q.cascade(96, 150, 4, (30, 13, 1)).cascade(-160, -160, 4, (30, 13, 1))
    q.coins(52, 24, "NE SO")
    q.semer([("rouleaux_tombes", 0), ("gravats", 0), ("rouleaux_tombes", 0), ("pile_tablettes", 0)], 18, 9)
    q.point(0, 0)


@salle("serment")
def _(q):
    q.p("rosace", 60, 1).p("autel", y=14, r=18)
    for s in (-1, 1):
        q.p("compteur", "leve", x=s * 46, y=52, rot=-14 * s, e=2.0, r=12).p("compteur", "bas", x=s * 46, y=-52, rot=180 - 40 * s, e=2.0, r=12)
        q.p("lampe_pied", x=s * 28, y=20, r=4).p("lampe_pied", x=s * 28, y=-16, r=4)
        q.p("lampes_gardiens", x=s * 92, y=26, rot=-90 * s, r=17)
    q.p("feu_repos", x=-88, y=-42, r=12).p("coussins", 0, x=-70, y=-56, r=7).p("tapis", 30, 18, "TapisR", x=-86, y=-44)
    q.p("coffre", 0, x=88, y=-54, rot=-140, r=7).p("jarres", 0, x=100, y=-30, r=7)
    q.pilastres([("tenture", 60, 16, "TissuRouge")], 84)
    q.lustres([(-60, 0), (60, 0)], 14, 50)
    q.tour([("banc",), ("jarres", 1)], 40, 6, 9)
    q.point(0, -30)


@salle("grand_livre")
def _(q):
    q.p("grand_livre", r=28).p("rayon", 110, 16)
    q.anneau([("compteur", "bas"), ("compteur", "tablette")], 8, 76, 22.5, r=11, e=1.6)
    q.anneau([LP], 8, 48, 0, r=4, sauf=(6,))
    q.p("tapis", 60, 18, "TapisB", y=-52, rot=90)
    for s in (-1, 1):
        q.p("ilot", 40, 56, 0, x=s * 78, y=92, r=0).p("ilot", 40, 56, 1, x=s * 80, y=-94, r=0)
        q.pris += [(s * 78, 92, 30), (s * 80, -94, 30)]
    q.tour([("jarres", 0), ("pile_tablettes", 0), ("banc",)], 40, 6, 9)
    q.semer([("rouleaux_tombes", 0), ("pile_tablettes", 0)], 6, 8)
    q.point(0, -72)


@salle("vannes")
def _(q):
    q.p("bassin", 30, 1, x=-8, y=-14, r=36)
    q.mur("roue_vanne", c="E", t=0, d=16, r=18, e=1.3).mur("roue_vanne", c="N", t=20, d=16, r=18, e=1.1).mur("roue_vanne", c="S", t=20, d=16, r=18, e=1.1)
    q.p("regle_eau", 40, x=-8, y=-14, z=.4, e=.8)
    q.mur("table_longue", c="N", t=-60, d=8, r=11)
    for x, y in ((-60, 60), (60, 60), (60, -70), (-62, -80)):
        q.p("lampe_pied", x=x, y=y, r=5)
    q.tour([("jarres", 2), ("coffre", 0), ("jarres", 1)], 40, 6, 9)
    q.semer([("jarres", 0), ("rouleaux_tombes", 0), ("banc",)], 6, 9)
    q.lustres([(-60, 30)], 14, 50)
    q.point(-70, 40)


@salle("monte_charge")
def _(q):
    q.p("cage_ascenseur", rot=-90, r=40)
    q.semer([("ballots", 0), ("ballots", 1), ("coffre", 1), ("jarres", 0), ("ballots", 2), ("tresor", 0)], 12, 10)
    q.tour([("ballots", 0), ("coffre", 0), ("jarres", 0)], 40, 8, 10)
    for x, y in ((60, 40), (-70, 70), (60, -46), (-70, -70)):
        q.p("lampe_pied", x=x, y=y, r=0)
    q.point(60, 0)


# ===== ailes, niveau 1 =====================================================
@salle("porche_a")
def _(q):
    q.p("balance", 34, y=70, r=20)
    for s in (-1, 1):
        q.p("stele", 22, x=s * 44, y=32, r=8).p("stele", 22, x=s * 44, y=-32, rot=180, r=8).p("lampe_pied", x=s * 24, y=26, r=4).p("lampe_pied", x=s * 24, y=-26, r=4)
    q.p("bat_dromadaire", x=-30, y=-66, rot=30, r=7).p("bat_dromadaire", x=10, y=-74, rot=80, r=7).p("ballots", 0, x=44, y=-70, r=9)
    q.tour([("jarres", 0), ("ballots", 1), ("banc",)], 40, 7, 9).semer([("ballots", 2), ("jarres", 1)], 5, 9).pilastres(BAN[1:], 44)
    q.point(0, 0)


@salle("caravanserail")
def _(q):
    q.p("bassin", 30, 0, r=36).p("compteur", "leve", z=.5, e=1.5)
    for i, (x, y, rot) in enumerate(((-162, 60, 90), (-162, -60, 90), (162, 66, -90), (162, -66, -90), (-60, 246, 0), (50, 246, 0), (-50, -246, 180), (60, -246, 180), (-70, 70, 40), (74, -70, 210))):
        q.p("tente", i % 2, x=x, y=y, rot=rot, r=19)
    for s in (-1, 1):
        q.p("auge", 60, x=s * 60, y=150, r=0).p("auge", 60, x=s * 60, y=-150, r=0)
        q.pris += [(s * 60 + d, y, 11) for d in (-22, 0, 22) for y in (150, -150)]
        for y in (-190, 190):
            q.p("lampe_pied", x=s * 90, y=y, r=4)
        q.p("feu_repos", x=s * 72, y=-100 * s - 0, r=10)
    q.semer([("bat_dromadaire",), ("ballots", 0), ("coffre", 1), ("bat_dromadaire",), ("ballots", 1), ("jarres", 0)], 34, 9)
    q.semer([("coussins", 0), ("tapis", 30, 18, "TapisR"), ("coussins", 1)], 8, 12)
    q.tour([("ballots", 2), ("jarres", 1), ("coffre", 0), ("ballots", 0)], 80, 7, 10)
    q.pilastres(BAN, 44)
    q.coins(48, 22, "NO SE")
    q.point(40, 0 - 40)


@salle("magasins")
def _(q):
    q.p("balance", 34, e=1.4, r=22)
    for x in (-104, 104):
        for y in (-62, 0, 62):
            q.p("ilot", 40, 56, 2 if y else 1, x=x, y=y, rot=90, r=0)
            q.pris += [(x, y + d, 12) for d in (-20, 0, 20)]
    q.semer([("jarres", 0), ("ballots", 0), ("jarres", 1), ("ballots", 1), ("coffre", 0), ("jarres", 0)], 34, 9)
    q.tour([("jarres", 0), ("ballots", 2), ("coffre", 1)], 40, 7, 9)
    for x, y in ((-50, 50), (50, 50), (50, -50), (-50, -50)):
        q.p("lampe_pied", x=x, y=y)
    q.lustres([(0, 60), (0, -60)], 14, 20)
    q.point(0, -40)


@salle("nid")
def _(q):
    q.p("tas", 62, 26, 1, x=-40, y=36, r=60).p("chute", 164, 6, x=-26, y=36).p("rayon", 164, 30, x=10, y=20)
    q.coins(70, 30).p("ossements", 0, x=96, y=-60, rot=30, r=26).p("ossements", 1, x=-110, y=-96, rot=100, r=26).p("ossements", 0, x=60, y=120, rot=-20, r=24, e=1.3)
    q.semer([("oeufs", 0), ("oeufs", 1), ("oeufs", 0)], 18, 14)
    q.p("colonne_tombee", 60, x=120, y=30, rot=60, r=26)
    q.semer([("gravats", 0), ("coquille", 0), ("ballots", 1), ("jarres", 2)], 16, 11)
    for t in (-80, 80):
        q.dune("O", t, 20, 46, 1).dune("E", t, 14, 30, 0)
    for x, y in ((60, -10), (-60, -60), (-120, 40), (30, 80), (120, 120), (0, -120)):
        q.p("lampe_pied", x=x, y=y)
    q.point(40, -20)


@salle("porche_b")
def _(q):
    for s in (-1, 1):
        q.p("sechoir", x=s * 36, y=60 * s, r=17).p("pile_tablettes", 0, x=s * 30, y=-44 * s, r=8).p("lampe_pied", x=s * 28, y=26, r=4).p("lampe_pied", x=s * 28, y=-26, r=4)
        q.p("socle", 12, 4, x=-s * 48, y=96 * s, r=9).p("compteur", "tablette", x=-s * 48, y=96 * s, z=4, rot=0 if s > 0 else 180, e=1.2)
    q.tour([("jarres", 0), ("pile_tablettes", 0), ("banc",)], 40, 7, 9).semer([("pile_tablettes", 0), ("jarres", 1)], 5, 8).pilastres(BAN[1:], 44)
    q.point(0, 0)


@salle("tablettes")
def _(q):
    for x, y in ((-62, -58), (62, 58), (62, -58), (-62, 58)):
        q.p("bassin_argile", x=x, y=y, r=21)
    for x in (-150, 150):
        for y in (-238, -80, 80, 238):
            q.p("sechoir", x=x, y=y, rot=90, r=0)
            q.pris += [(x, y + d, 9) for d in (-9, 9)]
    for y in (-246, 246):
        for x in (-60, 0, 60):
            q.p("sechoir", x=x, y=y, r=16)
    for x, y in ((0, -140), (0, 140), (-70, -150), (70, 150), (70, -150), (-70, 150)):
        q.p("table_longue", x=x, y=y, r=12)
    q.semer([("pile_tablettes", 0), ("jarres", 0), ("pupitre", 2), ("pile_tablettes", 0), ("pupitre", 2)], 34, 9)
    q.tour([("pile_tablettes", 0), ("jarres", 1), ("ballots", 1)], 80, 7, 10)
    q.anneau([LP], 8, 108, 22, r=4)
    q.lustres([(0, -90), (0, 90)], 14, 20).pilastres(BAN[1:], 44, 2, 2)
    q.dune("S", 120, 14, 30, 0).cascade(170, -170, 3, (22, 9, 0))
    q.semer([("sechoir",), ("bassin_argile",)], 10, 22, zone=(-190, -270, 190, 270), rot=90)
    q.point(0, 0)


@salle("fours")
def _(q):
    for s in (-1, 1):
        q.p("four_ruche", x=s * 112, y=-56, rot=-70 * s + 180, r=26).p("four_ruche", x=s * 112, y=44, rot=-110 * s + 180 * 0 if False else -90 * s, r=26)
    q.p("four_ruche", x=0, y=-86, rot=180, r=26, e=1.15)
    q.p("table_longue", x=0, y=10, r=11).p("sechoir", x=-40, y=60 + 20, r=17).p("sechoir", x=50, y=84, r=17)
    q.semer([("buches", 0), ("pile_tablettes", 0), ("buches", 0), ("jarres", 0), ("gravats", 0)], 14, 9)
    q.tour([("buches", 0), ("pile_tablettes", 0)], 40, 8, 10)
    for x in (-50, 50):
        q.p("lampe_pied", x=x, y=-20, r=4)
    q.lustres([(0, 30)], 14, 20)
    q.point(-30, 30)


@salle("fosse")
def _(q):
    q.p("rosace", 60, 1)
    q.anneau([("muret", 46, 112)], 8, 0, 22.5, 180, sauf=())
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        q.pris += [(112 * math.cos(a + d), 112 * math.sin(a + d), 10) for d in (-.2, -.1, 0, .1, .2)]
    for x, y, rot in ((150, 150, -45), (-150, 150, 45), (150, -150, -135), (-150, -150, 135)):
        q.p("socle", 16, 5, x=x, y=y, rot=rot, r=12).p("compteur", "bas", x=x, y=y, z=5, rot=rot, e=2.0)
    q.p("ossements", 1, x=50, y=60, rot=20, r=24).p("ossements", 0, x=-70, y=-50, rot=130, r=22)
    q.p("abri", 0, x=-60, y=50, rot=40, r=17).p("abri", 1, x=60, y=-56, rot=210, r=17)
    q.anneau([LP], 8, 128, 0, r=4)
    q.semer([("gravats", 0), ("jarres", 2), ("tas", 22, 5, 0), ("rouleaux_tombes", 0)], 12, 10)
    q.tour([("banc",), ("gravats", 0), ("jarres", 1)], 80, 8, 10)
    q.p("rayon", 144, 26)
    q.point(0, 0)


# ===== niveau 2 ============================================================
@salle("porche_c")
def _(q):
    for s in (-1, 1):
        q.p("ilot", 40, 56, 0, x=0, y=s * 62, r=0).p("echelle", 40, x=20 * s, y=s * 40, rot=0 if s > 0 else 180)
        q.pris += [(d, s * 62, 12) for d in (-20, 0, 20)]
        q.p("lampe_pied", x=s * 28, y=26, r=4).p("lampe_pied", x=-s * 28, y=-26, r=4)
    q.semer([("rouleaux_tombes", 0), ("pile_tablettes", 0)], 7, 9).tour([("rouleaux_tombes", 0), ("coffre", 0), ("jarres", 0)], 40, 7, 9)
    q.lustres([(0, 0)], 14, 50)
    q.point(0, 0)


@salle("rouleaux")
def _(q):
    for i, x in enumerate((-180, -108, -36, 36, 108, 180)):
        for s in (-1, 1):
            q.p("ilot", 72, 64, i % 2 * 2, x=x, y=s * 74, rot=90)
            q.pris += [(x, s * 74 + d, 13) for d in (-26, -9, 9, 26)]
            if i % 2 == 0:
                q.p("echelle", 40, x=x + 20, y=s * 74, rot=90)
        if i in (1, 4):
            q.p("pont", 86, x=x, y=0, z=71, rot=90)
    q.p("rouleau_geant", 70, x=0, y=0 - 0, z=.05, r=0)
    for x in (-144, -72, 0, 72, 144):
        q.p("lustre", 14, 30, x=x, y=0, z=q.H - 30)
        for s in (-1, 1):
            q.p("lampe_pied", x=x, y=s * 36, r=4)
    q.tour([("rouleaux_tombes", 0), ("table_longue",), ("ballots", 2), ("banc",)], 80, 8, 11)
    q.semer([("rouleaux_tombes", 0), ("pupitre", 0), ("panier", 86, 2), ("rouleaux_tombes", 0), ("pile_tablettes", 0)], 24, 8)
    q.cascade(-214, 176, 3, (22, 9, 0))
    q.point(0, 0)


@salle("echelles")
def _(q):
    for i, x in enumerate((-110, -55, 0, 55, 110)):
        for y in (-66, 10):
            if x == 0 and y > 0:
                continue
            q.p("ilot", 72, 40, 1 if i % 2 else 0, x=x, y=y, rot=90)
            q.pris += [(x, y + d, 13) for d in (-12, 0, 12)]
            q.p("echelle", 40, x=x + 19, y=y - 6, rot=90).p("echelle", 40, x=x - 19, y=y + 8, rot=-90)
    for i, (x, y) in enumerate(((-82, -28), (-28, 52), (28, -28), (82, 52), (28, 20), (-82, 60))):
        q.p("panier", 88, 10 + 9 * (i % 3), x=x, y=y)
    q.p("panier", 86, 2, x=0, y=30, r=8)
    q.tour([("rouleaux_tombes", 0), ("coffre", 1)], 40, 8, 9).semer([("rouleaux_tombes", 0), ("pile_tablettes", 0)], 10, 8)
    for x in (-28, 28):
        q.p("lampe_pied", x=x, y=76, r=4).p("lampe_pied", x=x * 3, y=-100, r=4)
    q.lustres([(-28, -50), (28, 64)], 14, 30)
    q.point(0, 70)


@salle("scribes")
def _(q):
    q.p("rouleau_geant", 70, x=-20, y=0, z=.05)
    for i in range(5):
        for j, y in enumerate((-150, -96, -46, 46, 96, 150)):
            x = -112 + 56 * i
            if q.libre(x, y, 8):
                q.p("scribe_assis", (i + j) % 3, x=x, y=y, rot=180 if y < 0 else 0, r=10)
    q.p("socle", 16, 5, x=116, y=0, r=12).p("compteur", "tablette", x=116, y=0, z=5, rot=-90, e=2.2)
    for x in (-84, -28, 28, 84):
        q.p("lampe_pied", x=x, y=24, r=4).p("lampe_pied", x=x, y=-24, r=4)
    q.tour([("stele", 22), ("jarres", 0), ("lampes_gardiens",), ("stele", 22)], 80, 9, 12)
    q.semer([("rouleaux_tombes", 0), ("pile_tablettes", 0), ("gravats", 0)], 12, 8)
    q.lustres([(-60, 0), (60, 0)], 14, 30)
    q.point(20, 0)


@salle("porche_d")
def _(q):
    for s in (-1, 1):
        q.p("casier_verre", s > 0 and 1 or 0, x=0, y=s * 74, rot=0 if s > 0 else 180, r=0)
        q.pris += [(d, s * 74, 9) for d in (-9, 9)]
        q.p("table_verrier", 0, x=s * 36, y=46 * s, r=10).p("lampe_pied", x=s * 28, y=26, r=4).p("lampe_pied", x=s * 28, y=-26, r=4)
    q.semer([("coquille", 0), ("jarres", 0)], 5, 12).tour([("jarres", 0), ("coffre", 0), ("table_verrier", 1)], 40, 8, 9).pilastres(BAN[:1], 60)
    q.point(0, 0)


@salle("verrerie")
def _(q):
    q.p("four_verrier", x=-80, y=66, r=48).p("four_verrier", x=80, y=-66, rot=30, r=48)
    for x, y, v in ((-80, 126, 0), (-30, 120, 1), (80, -126, 0), (30, -122, 1), (-130, 50, 1), (132, -50, 0), (-20, 30, 0), (20, -30, 1)):
        if q.libre(x, y, 8):
            q.p("table_verrier", v, x=x, y=y, rot=(x * 7) % 90, r=10)
    q.tour([("casier_verre", 0), ("casier_verre", 1), ("ballots", 2), ("casier_verre", 2)], 80, 6, 15)
    q.semer([("table_verrier", 0), ("coquille", 0), ("jarres", 0), ("table_verrier", 1), ("coffre", 1), ("buches", 0)], 24, 11)
    for x, y in ((-200, 0), (200, 0), (0, 80), (0, -80), (-200, -160), (200, 160)):
        q.p("lampe_pied", x=x, y=y + 26 if y == 0 else y, r=4)
    q.lustres([(-160, -60), (160, 60)], 14, 30)
    q.point(0, 0)


@salle("geants")
def _(q):
    k = 0
    for x in (-104, 0, 104):
        for y in (-96, 0, 96):
            if (x, y) == (0, -96) or not q.libre(x, y, 16):
                continue
            q.p("sablier", 46, 0 if k == 3 else 2, x=x, y=y, r=21)
            if k == 3:
                q.p("chute", 26, 3, x=x, y=y, z=6).p("rayon", 92, 20, x=x, y=y)
            k += 1
    q.p("echafaudage", 48, x=54, y=48, rot=90, r=0)
    q.pris.append((54, 48, 18))
    q.semer([("coquille", 1), ("sablier", 16, 0), ("table_verrier", 0), ("jarres", 0), ("banc",)], 14, 11)
    q.tour([("sablier", 16, 1), ("casier_verre", 0), ("jarres", 1)], 80, 8, 12)
    for x in (-52, 52):
        for y in (-52, 52):
            q.p("lampe_pied", x=x, y=y - 26, r=3)
    q.lustres([(0, -50)], 14, 30)
    q.point(0, -40)


@salle("silence")
def _(q):
    q.p("jardin_sec", 70, r=0).p("aiguille", 40, 0, r=70).p("rayon", 94, 26)
    q.anneau([("coquille", 0), ("sablier", 28, 2), ("coquille", 1), ("sablier", 16, 0)], 12, 104, 15, r=13)
    for x, y in ((-120, 150), (120, 150), (-120, -150), (120, -150)):
        q.p("coquille", 2, x=x, y=y, rot=x + y, r=20)
    q.anneau([LP], 6, 80, 0, r=4)
    q.tour([("banc",), ("casier_verre", 1), ("jarres", 1)], 80, 7, 12)
    q.semer([("coquille", 0), ("tas", 22, 5, 0), ("jarres", 2)], 10, 13)
    q.pilastres([("tenture", 60, 16, "TissuBleu")], 78)
    q.point(-90, 0)


# ===== niveau 3 ============================================================
@salle("porche_e")
def _(q):
    q.p("regle_eau", 60, y=64, r=14, e=1.3).p("barque", 0, x=-30, y=-66, rot=20, r=14)
    q.p("filet", 40, x=30, y=-60, rot=60, r=0)
    for s in (-1, 1):
        q.p("lampe_pied", x=s * 28, y=26, r=4).p("lampe_pied", x=s * 28, y=-26, r=4)
    q.semer([("jarres", 2), ("jarres", 0), ("gravats", 0)], 6, 9).tour([("jarres", 0), ("coffre", 0), ("ballots", 1)], 40, 8, 9)
    q.point(0, 0)


@salle("citerne")
def _(q):
    for x in (-200, -80, 0, 80, 200):
        for y in (-200, -40, 40, 200):
            if q.libre(x, y, 13):
                q.p("colonne", 118, "c", x=x, y=y, r=13)
    for x, y, v, rot in ((-120, 40, 0, 30), (150, -60, 1, 110), (30, 250, 0, 70), (-190, -120, 1, 10)):
        q.p("barque", v, x=x, y=y, rot=rot, r=15)
    q.p("quai", 80, x=-140, y=q.L - 24, r=0).p("quai", 80, x=130, y=-q.L + 24, rot=180)
    q.pris += [(-140 + d, q.L - 24, 16) for d in (-40, -10, 20, 50)] + [(130 + d, -q.L + 24, 16) for d in (-50, -20, 10, 40)]
    q.p("regle_eau", 60, x=0, y=100, r=13, e=1.4).p("regle_eau", 60, x=0, y=-100, r=13, e=1.4)
    q.semer([("jarres", 2), ("gravats", 0), ("jarres", 0), ("tas", 22, 5, 0), ("pile_tablettes", 0)], 26, 11)
    q.semer([LP], 14, 5)
    q.cascade(196, 110, 5, (40, 14, 0)).cascade(-206, 90, 4, (30, 13, 1))
    q.tour([("jarres", 0), ("gravats", 0), ("coffre", 0)], 80, 8, 10)
    q.p("ossements", 0, x=70, y=-250, rot=10, r=20)
    q.lustres([(-120, 0), (120, 0)], 14, 50)
    q.point(0, 0)


@salle("quai")
def _(q):
    for x in (-130, -40, 50):
        q.p("quai", 80, x=x - 10, y=-q.L + 22, rot=0)
        q.pris += [(x - 10 + d, -q.L + 22, 17) for d in (-32, 0, 32)]
    for i, (x, y, rot) in enumerate(((-140, -20, 70), (-80, 10, 100), (-10, -40, 20), (70, 0, 80), (140, -30, 40), (150, 60, 100))):
        q.p("barque", i % 2, x=x, y=y, rot=rot, r=15)
    for x, y, rot in ((-110, 70, 10), (100, 76, -8)):
        q.p("filet", 40, x=x, y=y, rot=rot).pris.extend([(x - 12, y, 9), (x + 12, y, 9)])
    q.semer([("ballots", 0), ("jarres", 0), ("coffre", 1), ("jarres", 2)], 18, 9)
    for x in (-150, -60, 30, 120):
        q.p("lampe_pied", x=x, y=36, r=4)
    q.tour([("ballots", 1), ("jarres", 1), ("filet", 40)], 80, 8, 12)
    q.p("panier", 106, 3, x=170, y=-80, r=8).cascade(170, 90, 3, (22, 9, 0))
    q.lustres([(0, 20)], 14, 50)
    q.point(-40, 60)


@salle("siphon")
def _(q):
    q.p("entonnoir", 62, r=82).p("rayon", 120, 30)
    q.mur("gueule_ver", 16, c="O", t=-90, d=6, r=20, e=1.3).mur("gueule_ver", 16, c="O", t=80, d=6, r=20).mur("gueule_ver", 16, c="N", t=60, d=6, r=20, e=1.5)
    q.mur("gueule_ver", 16, c="S", t=-60, d=6, r=20, e=1.4).mur("gueule_ver", 16, c="S", t=70, d=6, r=20)
    q.mur("gueule_ver", 16, c="E", t=110, d=6, r=20, e=1.2)
    q.p("ossements", 1, x=-100, y=130, rot=40, r=20).p("ossements", 0, x=96, y=-140, rot=150, r=20)
    q.cascade(110, 150, 5, (34, 14, 1))
    q.semer([("gravats", 0), ("jarres", 2), ("tas", 22, 9, 0), ("coquille", 0), ("barque", 1)], 14, 11)
    q.semer([LP], 9, 5)
    q.point(100, 60)


@salle("porche_f")
def _(q):
    for s in (-1, 1):
        q.p("jardiniere", 0, x=-30 * s, y=s * 44, r=14).p("jardiniere", 1, x=30 * s, y=s * 60, r=14).p("arbre_verre", 1, x=-20 * s, y=s * 88, r=10, e=.8)
        q.p("lampe_pied", x=s * 28, y=24, r=4).p("lampe_pied", x=s * 28, y=-24, r=4)
    q.tour([("banc",), ("jarres", 0)], 40, 7, 9).semer([("coquille", 0), ("jarres", 1)], 4, 10)
    q.pilastres(BAN[:1], 80)
    q.point(0, 0)


@salle("jardin_verre")
def _(q):
    q.p("kiosque", e=1.3, r=36).p("bassin", 24, 1, e=.5, z=1.2)
    for i, (x, y) in enumerate(((-70, 78), (72, 82), (-78, -84), (70, -78), (-190, 60), (190, 64), (-190, -70), (192, -66), (-64, 236), (70, 240), (-70, -238), (60, -240), (-200, 236), (200, -236))):
        if q.libre(x, y, 9):
            q.p("arbre_verre", i % 3, x=x, y=y, rot=50 * i, r=13, e=1.0 + .18 * (i % 3))
    for x in (-110, 110):
        for y in (-34, 34):
            q.p("jardiniere", (x > 0) * 1, x=x, y=y, r=14)
    for y in (-150, 150):
        for x in (-48, 0, 48):
            q.p("jardiniere", 0 if x else 1, x=x, y=y, r=0)
            q.pris += [(x - 7, y, 8), (x + 7, y, 8)]
    q.semer([("jardiniere", 1), ("banc",), ("jardiniere", 0), ("coquille", 0), ("arbre_verre", 1), ("jarres", 1)], 34, 13)
    q.tour([("jardiniere", 0), ("arbre_verre", 1), ("jardiniere", 1), ("banc",)], 80, 9, 13)
    q.semer([LP], 10, 5)
    q.p("rayon", 122, 30, x=0, y=0)
    q.point(0, 60)


@salle("serre")
def _(q):
    for x, y in ((-90, 40), (-90, -20), (90, 40), (90, -20), (0, -70)):
        q.p("cloche_serre", 0 if x < 0 else 1, x=x, y=y, r=17, e=1.2)
    q.tour([("casier_graines", 0), ("casier_graines", 1), ("table_longue",)], 40, 5, 14)
    q.semer([("jardiniere", 0), ("jarres", 0), ("arbre_verre", 1), ("jardiniere", 1), ("coffre", 1)], 16, 12)
    for x in (-40, 40):
        q.p("lampe_pied", x=x, y=70, r=4).p("lampe_pied", x=x, y=-40, r=4)
    q.lustres([(0, 20)], 14, 50)
    q.point(0, 20)


@salle("oracle")
def _(q):
    q.p("bassin_oracle", r=56).p("rayon", 122, 26)
    q.anneau([("coussins", 0), LP, ("coussins", 1), ("lampe_pied",)], 16, 70, 11, r=7)
    q.anneau([("paravent", 0)], 6, 116, 30, r=0)
    for i in range(6):
        a = math.radians(30 + 60 * i)
        q.pris += [(116 * math.cos(a) - d * math.sin(a), 116 * math.sin(a) + d * math.cos(a), 9) for d in (-16, 0, 16)]
    q.p("stele", 34, x=118, y=0, rot=-90, r=9)
    q.tour([("jarres", 0), ("jardiniere", 0), ("coffre", 0)], 80, 8, 12)
    q.semer([("jarres", 1), ("jardiniere", 1), ("coussins", 0), ("rouleaux_tombes", 0)], 14, 11)
    q.pilastres([("tenture", 60, 16, "TissuRouge"), ("tenture", 60, 16, "TissuBleu")], 84)
    q.point(-90, 0)


# ===== niveau 4 ============================================================
@salle("porche_g")
def _(q):
    for i, (x, y) in enumerate(((-30, 50), (36, 74), (30, -48), (-34, -78))):
        q.p("bloc_taille", i % 3, x=x, y=y, rot=30 * i, r=14)
    q.p("tete", 1, x=-40, y=96, rot=30, r=12, e=.8)
    q.mur("echafaudage", 48, c="O", t=20, d=10, r=16).mur("echafaudage", 48, c="E", t=-40, d=10, r=16)
    q.mur("tete", 0, c="E", t=60, d=16, r=18, e=1.6).mur("bloc_taille", 0, c="O", t=-70, d=14, r=16, e=1.6)
    for s in (-1, 1):
        q.p("lampe_pied", x=s * 28, y=24, r=4).p("lampe_pied", x=s * 28, y=-24, r=4)
    q.semer([("gravats", 0), ("buches", 0), ("jarres", 1)], 6, 9).tour([("buches", 0), ("gravats", 0), ("coffre", 0)], 40, 8, 9)
    q.point(0, 0)


@salle("carriere")
def _(q):
    for i, (x, y, rot) in enumerate(((-80, 70, 20), (90, 66, -30), (-86, -76, 160), (84, -80, 200))):
        q.p("colosse_brut", 0, x=x, y=y, rot=rot, r=28, e=1.0 + .15 * (i % 2))
        q.p("echafaudage", 48, x=x + (34 if x > 0 else -34), y=y, rot=90 + rot * 0, r=0)
        q.pris.append((x + (34 if x > 0 else -34), y, 17))
    q.p("grue", x=0, y=130, rot=20, r=26, e=1.2).p("grue", x=10, y=-150, rot=200, r=26, e=1.2)
    q.p("tete", 0, x=0, y=236, rot=0, r=18, e=1.2).p("tete", 2, x=-190, y=0 + 40, rot=60, r=14).p("tete", 1, x=0, y=-250, rot=180, r=14)
    q.semer([("bloc_taille", 0), ("bloc_taille", 1), ("gravats", 0), ("bloc_taille", 2), ("buches", 0)], 30, 14)
    q.semer([LP], 14, 5)
    q.tour([("bloc_taille", 1), ("gravats", 0), ("coffre", 0), ("buches", 0)], 80, 10, 12)
    q.cascade(-208, 240, 5, (34, 14, 1))
    q.point(0, 0)


@salle("visages")
def _(q):
    for i, (x, y, rot, e) in enumerate(((-100, 56, 40, 1.4), (-20, 72, 10, 1.7), (74, 58, -40, 1.3), (112, -30, -80, 1.5), (-112, -40, 80, 1.2), (60, -70, 200, 1.1), (-52, -10, 20, .9))):
        q.p("tete", i % 3, x=x, y=y, rot=rot, r=15 * e, e=e)
    q.p("echafaudage", 48, x=18, y=36, rot=0, r=17).p("table_longue", x=20, y=-20, rot=20, r=11)
    q.semer([("bloc_taille", 0), ("gravats", 0), ("bloc_taille", 1), ("pile_tablettes", 0)], 10, 12)
    q.semer([LP], 7, 5).tour([("buches", 0), ("coffre", 1), ("gravats", 0)], 40, 9, 10)
    q.lustres([(0, 0)], 14, 50)
    q.point(-20, -60)


@salle("couche")
def _(q):
    q.p("geant_couche", x=-24, y=-20, rot=90, r=0)
    for y in range(-80, 91, 20):
        q.pris.append((-24, y, 40))
    q.p("tas", 62, 26, 1, x=-60, y=110, r=50).p("rayon", 122, 30, x=-24, y=-20)
    q.coins(70, 30).p("echafaudage", 48, x=54, y=50, rot=90, r=17).p("tete", 1, x=100, y=120, rot=-50, r=16, e=1.2)
    q.p("grue", x=100, y=-126, rot=120, r=24)
    q.semer([("bloc_taille", 0), ("gravats", 0), ("tas", 22, 9, 0), ("jarres", 2), ("bloc_taille", 2)], 14, 13)
    q.semer([LP], 9, 5)
    q.tour([("bloc_taille", 1), ("gravats", 0)], 80, 10, 12)
    q.cascade(120, 40, 5, (34, 14, 1))
    q.point(80, 0)


@salle("porche_h")
def _(q):
    for i in range(3):
        for s in (-1, 1):
            q.p("stele", 34 if i == 1 else 26, x=-44 + 44 * i, y=s * 40, rot=0 if s > 0 else 180, r=9)
    q.p("socle", 16, 5, y=90, r=12).p("compteur", "leve", y=90, z=5, e=1.6).p("stele", 34, y=-88, rot=180, r=9)
    for s in (-1, 1):
        q.p("lampe_pied", x=s * 24, y=26, r=4).p("lampe_pied", x=s * 24, y=-26, r=4)
    q.tour([("jarres", 0), ("banc",), ("coffre", 0)], 40, 7, 9).semer([("jarres", 1), ("rouleaux_tombes", 0)], 5, 9).pilastres([("tenture", 60, 16, "TissuRouge")], 84)
    q.point(0, 0)


@salle("enigmes")
def _(q):
    for i, x in enumerate((-180, -120, -60, 0, 60, 120, 180)):
        for j, y in enumerate((-230, -170, -110, -50, 50, 110, 170, 230)):
            if (i + j) % 2 or (i * 5 + j * 3) % 7 == 0 or not q.libre(x, y, 12):
                continue
            rot = 0 if (i + 2 * j) % 3 else 90
            if (i, j) in ((3, 3), (3, 4)):
                continue
            q.p("paravent", 0, x=x, y=y, rot=rot + (180 if j % 4 > 1 else 0))
            c, s = math.cos(math.radians(rot)), math.sin(math.radians(rot))
            q.pris += [(x + c * d, y + s * d, 9) for d in (-16, 0, 16)]
    q.p("rosace", 60, 1)
    q.semer([("socle", 12, 4), ("stele", 22), ("sablier", 16, 0), ("banc",)], 14, 11)
    q.semer([LP], 22, 5)
    q.tour([("jarres", 0), ("banc",), ("coffre", 0), ("stele", 22)], 80, 8, 11)
    q.lustres([(-120, 0), (120, 0), (0, 140), (0, -140)], 14, 50)
    q.point(0, 0)


@salle("voix")
def _(q):
    for i in range(8):
        a = 22.5 + 45 * i
        q.p("cornet", 0, x=70 * math.cos(math.radians(a)) * 1.35, y=70 * math.sin(math.radians(a)) - 6, rot=a - 90, r=13, e=1.3)
    q.p("rosace", 60, 0, y=-6).p("autel", y=-6, r=18, e=.8)
    q.tour([("cornet", 0), ("banc",), ("jarres", 0)], 80, 14, 13)
    q.semer([("pupitre", 0), ("rouleaux_tombes", 0), ("coussins", 0), ("pile_tablettes", 0)], 10, 9)
    q.semer([LP], 7, 5).pilastres([("tenture", 60, 16, "TissuBleu")], 84)
    q.lustres([(0, -6)], 14, 50)
    q.point(0, 40)


@salle("sphinge")
def _(q):
    q.p("estrade", x=112, y=0, rot=-90)
    for y in range(-56, 57, 14):
        q.pris += [(120, y, 20), (96, y, 18)]
    q.p("rayon", 122, 30, x=40, y=0).p("rosace", 60, 1, x=-20)
    for s in (-1, 1):
        q.p("compteur", "bas", x=60, y=90 * s, rot=-90 - 30 * s, e=2.4, r=14)
        for i, x in enumerate((-110, -60, -10)):
            q.p("tresor", i % 2, x=x + 10, y=s * (118 + 12 * (i % 2)), r=11).p("socle", 12, 4, x=x, y=s * 60, r=9).p(("sablier", "pile_tablettes", "coffre")[i], *((16, 2) if i == 0 else (0,)), x=x, y=s * 60, z=4)
    q.semer([("stele", 22), ("coffre", 1), ("jarres", 0), ("coussins", 1), ("tresor", 0)], 14, 11)
    q.semer([LP], 9, 5).tour([("tresor", 1), ("banc",), ("coffre", 0)], 80, 9, 11)
    q.pilastres([("tenture", 60, 16, "TissuRouge"), ("tenture", 60, 16, "TissuBleu")], 84)
    q.point(-60, 0)


# ===== donjon ==============================================================
@salle("seuil")
def _(q):
    q.p("rosace", 60, 0)
    for i, x in enumerate((-60, 60)):
        q.p("socle", 16, 5, x=x, y=0, r=12).p("sablier", 28, i, x=x, y=0, z=5, e=.9)
    q.p("herse", y=44, r=0, e=1.0)
    q.pris += [(-18, 44, 9), (18, 44, 9)]
    for s in (-1, 1):
        q.p("stele", 34, x=s * 38, y=42, r=9).p("compteur", "leve", x=s * 88, y=30, rot=-60 * s, e=1.8, r=12).p("lampe_pied", x=s * 26, y=10, r=4).p("lampe_pied", x=s * 26, y=-30, r=4)
    q.tour([("jarres", 0), ("banc",)], 40, 7, 9).pilastres([("tenture", 60, 16, "TissuRouge")], 74)
    q.lustres([(0, 0)], 14, 30)
    q.point(0, 0)


@salle("pupitres")
def _(q):
    for y0, sens in ((-30, 1), (62, -1)):         # deux barricades en quinconce
        for i in range(11):
            x = -190 + 26 * i if sens > 0 else 190 - 26 * i
            q.p("pupitre", 1, x=x, y=y0 + 6 * math.sin(i * 1.7), rot=(47 * i) % 360, r=9)
            q.p("pupitre", (0, 1, 2)[i % 3], x=x + 12, y=y0 + 8 + 5 * math.sin(i * 2.3), rot=(83 * i) % 360, r=8)
            if i % 2:
                q.p("ballots", i % 3, x=x + 6, y=y0 - 8, rot=20 * i, r=8)
    q.semer([("pupitre", 1), ("rouleaux_tombes", 0), ("pupitre", 1), ("gravats", 0), ("pile_tablettes", 0)], 26, 10)
    q.cascade(-230, 110, 5, (40, 14, 0)).cascade(230, -100, 5, (34, 14, 1)).cascade(60, 118, 3, (22, 9, 0))
    q.p("ilot_penche", 80, 56, x=-200, y=-90, rot=60, r=0).p("abri", 0, x=100, y=10, rot=20, r=16)
    q.pris.append((-200, -90, 34))
    q.semer([LP], 12, 5).tour([("pile_tablettes", 0), ("rouleaux_tombes", 0), ("coffre", 0)], 80, 7, 10)
    q.lustres([(-120, 0), (120, 0)], 14, 30)
    q.point(0, 20)


@salle("neuf_sabliers")
def _(q):
    q.p("rosace", 90, 0).p("rayon", 86, 30)
    for i in range(9):
        a = math.radians(40 * i + 90)
        x, y = 106 * math.cos(a), 106 * math.sin(a)
        if abs(x) < 10:
            y -= 10
        q.p("socle", 16, 5, x=x, y=y, rot=40 * i, r=13).p("sablier", 28, (0, 2, 1)[i % 3], x=x, y=y, z=5, e=.95)
    q.anneau([LP], 9, 78, 70, r=4)
    q.p("socle", 12, 4, r=9).p("pile_tablettes", 0, z=4)
    q.semer([("stele", 26), ("jarres", 0), ("rouleaux_tombes", 0), ("coquille", 0), ("banc",)], 16, 11)
    q.tour([("banc",), ("table_longue",), ("jarres", 0)], 80, 8, 11).coins(44, 22, "NO SE")
    q.point(0, -40)


@salle("contrepoids")
def _(q):
    q.p("balance", 34, y=-10, e=2.4, r=30)
    for i, (x, y) in enumerate(((-120, 100), (120, 100), (-120, -100), (120, -110), (0, 130))):
        q.p("plateau_suspendu", 70 if i % 2 else 62, x=x, y=y, z=q.H)
    q.semer([("bloc_taille", 0), ("abri", 0), ("bloc_taille", 1), ("abri", 1), ("bloc_taille", 2)], 9, 17)
    q.semer([("gravats", 0), ("jarres", 0), ("buches", 0), ("ballots", 0)], 14, 9)
    q.semer([LP], 9, 5).tour([("ballots", 1), ("jarres", 1), ("coffre", 0)], 80, 8, 10)
    q.point(-70, 0)


@salle("mure")
def _(q):
    q.p("enclume", y=10, r=18).p("rayon", 92, 20, y=10)
    q.p("table_longue", x=-56, y=60, rot=60, r=11).p("sechoir", x=-70, y=-60, r=17)
    q.semer([("buches", 0), ("coffre", 1), ("gravats", 0), ("jarres", 0), ("ballots", 0), ("bloc_taille", 0)], 12, 11)
    q.tour([("buches", 0), ("coffre", 0), ("gravats", 0)], 40, 8, 9).semer([LP], 5, 5)
    q.lustres([(0, 10)], 14, 30)
    q.point(60, 0)


@salle("dettes")
def _(q):
    q.p("rosace", 60, 1).p("table_longue", r=11).p("tapis", 30, 18, "TapisR", z=.2)
    q.anneau([("contrats",)], 7, 70, 0, r=0)
    for i in range(7):
        a = math.radians(360 / 7 * i)
        q.pris += [(70 * math.cos(a) - d * math.sin(a), 70 * math.sin(a) + d * math.cos(a), 6) for d in (-10, 0, 10)]
    q.anneau([LP], 7, 46, 25, r=4)
    q.semer([("coffre", 1), ("tresor", 0), ("coffre", 0), ("jarres", 0)], 9, 9)
    q.tour([("coffre", 0), ("pile_tablettes", 0), ("casier_graines", 0)], 40, 6, 9)
    q.lustres([(0, 0)], 14, 30)
    q.point(0, -34)


@salle("scelles")
def _(q):
    _marches(q, 2, [("jarres", 2), ("ballots", 0), ("ballots", 1), ("jarres", 0)])
    P("grappe", 1, x=q.cx - 88, y=q.cy + 30, z=q.z + 210)
    P("grappe", 1, x=q.cx + 88, y=q.cy - 60, z=q.z + 180)


def _marches(q, haut, quoi):
    """Habille une salle-escalier descendant vers -Y : lampes, objets, sable, bannières."""
    zh, zb = plan.Z[haut], q.z
    n = round((zh - zb) / 26)
    y0 = q.L - (2 * q.L - 48.1 * n) / 2
    for i in range(n):
        y, z = y0 - 48.1 * (i + .5), zh - 26 * i - 13
        for s in (-1, 1):
            x = 76 * s
            if (i + (s > 0)) % 2:
                P("lampe_pied", x=q.cx + x, y=q.cy + y, z=z + 1)
            else:
                k = quoi[(i + (s > 0) * 2) % len(quoi)]
                P(k[0], *k[1:], x=q.cx + x * 1.1, y=q.cy + y, z=z + 1, rot=70 * i)
        P("tenture", 60, 16, "TissuBleu" if i % 2 else "TissuRouge", x=q.cx - 112, y=q.cy + y, z=z + 84, rot=90)
        P("tenture", 60, 16, "TissuRouge" if i % 2 else "TissuBleu", x=q.cx + 112, y=q.cy + y, z=z + 84, rot=-90)
    P("chute", 130, 5, x=q.cx + 100, y=q.cy + 40, z=q.z + 84)
    P("chute", 100, 3, x=q.cx - 98, y=q.cy - 30, z=q.z + 60)
    P("rayon", 200, 20, x=q.cx, y=q.cy, z=q.z + 40)


@salle("effondree")
def _(q):
    for i, (x, y, rot) in enumerate(((-104, 70, 90), (-104, -20, 100), (104, 20, -90), (40, 110, 0), (110, 120, -60))):
        q.p("ilot_penche", 80, 56, x=x, y=y, rot=rot)
        q.pris.append((x, y, 32))
    q.p("tas", 62, 26, 1, x=-90, y=-110, r=46).cascade(20, -110, 5, (40, 14, 0))
    q.p("colonne_tombee", 60, x=60, y=-60, rot=60, r=22).p("rayon", 122, 26, x=0, y=20)
    q.semer([("gravats", 0), ("rouleaux_tombes", 0), ("tas", 22, 9, 0), ("gravats", 0), ("pile_tablettes", 0)], 22, 10)
    q.semer([LP], 9, 5).coins(52, 24)
    q.point(0, 40)


@salle("clos")
def _(q):
    q.p("pousse", r=30).p("rayon", 122, 26)
    q.anneau([("jardiniere", 0), ("banc",), ("jardiniere", 1), ("banc",)], 8, 62, 22.5, r=11)
    q.semer([("arbre_verre", 1), ("jarres", 2), ("tas", 22, 5, 0), ("jarres", 0)], 10, 11).semer([LP], 6, 5)
    q.tour([("jarres", 0), ("banc",)], 40, 7, 9)
    q.point(40, -46)


@salle("lampes")
def _(q):
    q.p("feu_repos", r=14).p("tapis", 30, 18, "TapisB", y=-18).p("rayon", 110, 16)
    q.anneau([("coussins", 0), ("coussins", 1)], 4, 26, 0, r=8)
    q.anneau([("lampes_gardiens",)], 8, 68, 22.5, r=0)
    for i in range(8):
        a = math.radians(22.5 + 45 * i)
        q.pris += [(68 * math.cos(a) - d * math.sin(a), 68 * math.sin(a) + d * math.cos(a), 9) for d in (-9, 9)]
    q.tour([("stele", 22), ("banc",), ("jarres", 0)], 40, 7, 9)
    q.semer([("coffre", 0), ("pile_tablettes", 0)], 4, 8)
    q.point(0, -40)


@salle("dernier_jour")
def _(q):
    _marches(q, 3, [("pile_tablettes", 0), ("rouleaux_tombes", 0), ("stele", 22), ("gravats", 0)])


@salle("verrous")
def _(q):
    for i, y in enumerate((-74, 74)):
        q.p("herse", x=0, y=y)
        for s in (-1, 1):
            for d in (40, 76):
                q.p("paravent", 0, x=s * d, y=y)
                q.pris += [(s * d + e, y, 9) for e in (-16, 0, 16)]
    for s in (-1, 1):
        q.p("herse", x=s * 60, y=10, rot=90, e=.9).pris.extend([(s * 60, 24, 7), (s * 60, -4, 7)])
        q.p("abri", 0, x=s * 40, y=36, rot=90 * s, r=14)
        q.p("compteur", "bas", x=s * 96, y=0, rot=-90 * s, e=2.0, r=12)
    q.semer([LP], 9, 5).semer([("gravats", 0), ("jarres", 0), ("coffre", 0)], 8, 9).tour([("banc",), ("jarres", 1)], 40, 7, 9)
    q.point(0, 0)


@salle("cuivre")
def _(q):
    q.p("socle", 16, 5, r=12).p("sablier", 28, 0, z=5).p("rayon", 122, 20)
    q.anneau([("tresor", 0), ("tresor", 1)], 6, 48, 30, r=11).anneau([("coffre", 1), ("coffre", 0)], 8, 76, 0, r=8)
    q.tour([("tresor", 0), ("sablier", 16, 0), ("coffre", 1), ("casier_graines", 1)], 40, 8, 10)
    q.semer([("contrats",), ("pile_tablettes", 0), ("tresor", 1)], 6, 11).semer([LP], 6, 5)
    q.lustres([(0, 0)], 14, 50)
    q.point(0, -30)


@salle("tribune")
def _(q):
    q.p("vitrage_tribune", 234, y=q.L - 3)
    for y in (18, -8):
        for x in (-84, -56, -28, 28, 56, 84):
            q.p("banc", x=x, y=y, rot=180, r=8)
    for s in (-1, 1):
        q.p("compteur", "tablette", x=s * 98, y=52, rot=-20 * s, e=1.5, r=11).p("lampe_pied", x=s * 14 * 1.4, y=40, r=4).p("lampe_pied", x=s * 70, y=52, r=4)
        q.p("sablier", 16, 0, x=s * 40, y=54, r=7)
    q.tour([("jarres", 0), ("stele", 22)], 40, 7, 9, cotes="SEO").pilastres([("tenture", 60, 16, "TissuRouge")], 84)
    q.p("tapis", 60, 18, "TapisR", y=-20, rot=90)
    q.point(0, 20)


# ===== secrets, repos ======================================================
@salle("ombres")
def _(q):
    q.p("rosace", 90, 0, r=0).p("aiguille", 40, 0, r=10, e=.8).p("rayon", 62, 20, x=0, y=0)
    q.anneau([("stele", 22), LP], 12, 98, 15, r=8)
    q.semer([("jarres", 0), ("banc",), ("pile_tablettes", 0)], 6, 9).tour([("jarres", 1), ("banc",)], 40, 7, 9)
    q.point(0, -40)


@salle("lune")
def _(q):
    q.p("rosace", 78, 1).p("aiguille", 40, 1, r=10, e=.7)
    q.anneau([("coquille", 0), LP, ("sablier", 16, 2)], 9, 74, 20, r=11)
    q.semer([("jarres", 0), ("coffre", 1), ("tresor", 0), ("rouleaux_tombes", 0)], 8, 10).tour([("banc",), ("jarres", 1)], 40, 7, 9)
    q.pilastres(BAN[:1], 44)
    q.point(0, -40)


@salle("contrebandier")
def _(q):
    q.p("tapis", 30, 18, "TapisR").p("coussins", 0, x=-6, r=8).p("table_longue", x=26, y=30, r=11).p("lampe_pied", x=-26, y=26, r=4).p("lampe_pied", x=30, y=-40, r=4)
    q.mur("lit", 1, c="O", t=30, d=6, r=9, drot=90)
    q.tour([("ballots", 0), ("coffre", 1), ("jarres", 0), ("ballots", 1)], 40, 8, 10).semer([("tresor", 0), ("ballots", 2), ("coffre", 1)], 6, 9)
    q.point(0, -20)


@salle("cellule")
def _(q):
    q.p("pupitre", 0, x=0, y=20, r=9).p("lampe_pied", x=14, y=26, r=4).p("rouleau_geant", 70, y=-30, z=.05).p("rayon", 92, 20, y=20)
    q.mur("lit", 0, c="O", t=40, d=6, r=9, drot=90)
    q.semer([("rouleaux_tombes", 0), ("pile_tablettes", 0), ("rouleaux_tombes", 0)], 16, 9).tour([("pile_tablettes", 0), ("rouleaux_tombes", 0), ("coffre", 0)], 40, 7, 9)
    q.semer([LP], 3, 5)
    q.point(40, 0)


@salle("page")
def _(q):
    q.p("rosace", 60, 0).p("vitrine_page", r=13).p("rayon", 122, 16)
    q.anneau([("compteur", "bas")], 6, 70, 30, r=11, e=1.5).anneau([LP], 6, 44, 0, r=4)
    q.coins(52, 24).semer([("jarres", 2), ("rouleaux_tombes", 0), ("banc",)], 8, 9)
    q.point(0, -30)


@salle("compteurs")
def _(q):
    q.p("feu_repos", r=14).p("rosace", 60, 1)
    q.anneau([("scribe_assis", 0), ("scribe_assis", 1), ("scribe_assis", 2)], 7, 62, 51, r=11)
    q.anneau([("coussins", 0), ("coussins", 1)], 4, 28, 45, r=7)
    q.tour([("lampes_gardiens",), ("stele", 22), ("jarres", 0)], 80, 10, 12).semer([("coffre", 0), ("banc",), ("jarres", 1)], 7, 9)
    q.lustres([(0, 0)], 14, 50)
    q.point(0, 36)
