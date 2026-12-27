"""Temple-Colosse : maquette en volumes gris (étape 1). sh tools/blender/file4.sh .../temple_colosse_maquette.py"""
import sys, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from temple_colosse_corps import *  # noqa: E402,F401,F403

lots, cols = geant()
k = kit("corps")
for (o, m), l in lots.items():
    k.met(m, l)
print("GEANT", k.triangles())
V = np.concatenate([m.V for l in lots.values() for m in l])
print("bornes", V.min(0), V.max(0))
b = kit("blocs")
b.met("Verte", bloc(-560, 560, 160, 880, 0, 190, 3))
b.met("Verte", bloc(-520, 520, 130, 160, 0, 46, 2))
b.met("Verte", bloc(-440, 260, 60, 130, 0, 26, 2))
for i, s in enumerate((-1, 1)):
    q = kit(f"aile{i}")
    q.met("Grise", bloc(min(s * 640, s * 1200), max(s * 640, s * 1200), -480, 960, 0, 90, 3))
    q.met("Roche", bloc(min(s * 480, s * 1200), max(s * 480, s * 1200), -1200, -480, 0, 70, 3))
    q.met("Sombre", bloc(min(0, s * 1200), max(0, s * 1200), 960, 1200, 0, 160, 3))
    P(f"aile{i}", 0, 0)
P("corps", 0, 0)
P("blocs", 0, 0)
for q in bat.kits.values():
    q.fermer()
bat.construire()
terrain()
comme_roblox()
bat.apercu = SCRATCH
v = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
V_ = {"face": ((0, -2300, 330), (0, 200, 600), 30), "loin": ((-1900, -2100, 900), (0, 200, 520), 30), "main": ((40, -1010, 12), (-30, 0, 330), 20),
      "dos": ((1700, 2300, 900), (0, 300, 560), 30), "profil": ((-2600, 60, 420), (0, 60, 560), 30), "tete": ((-140, -700, 950), (-60, 250, 1060), 42)}
joueur((52, -985, 0), (0, -900, 0), (-20, -700, 26))
for n in v or V_:
    c, t, f = V_[n]
    bat.rendre(f"maq_{n}.png", c, t, f, (960, 640), 6, ambiance=.6)
