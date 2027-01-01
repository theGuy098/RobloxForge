"""Feuillancre : écriture de la pose (pose.json, poser.luau) et vue de dessus. Appelé par feuillancre_ville.py."""
import json
import math
import pathlib
import subprocess
import tempfile

import numpy as np

import feuillancre_ville as fv

n3 = fv.n3

LUAU = r"""-- Écrit par tools/carte/feuillancre_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesFeuillancre"). Relançable et réversible.
--   local M = require(flc_pose.poser)  -- ce fichier en ModuleScript, ses ouvrages_N à côté (flc_ville.rbxm)
--   M.poser({ debut = 1, secondes = 100 })  -- relancer avec le « debut » rendu tant qu'il répond « à suivre »
--   M.retirer()                        -- enlève la ville et remet les arbres déplacés
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local M = {}
local BIB, NOM = "ModelesFeuillancre", "Feuillancre"

local function lignes(t)
	local r = {}
	for ligne in string.gmatch(t, "[^\n]+") do
		table.insert(r, string.split(ligne, " "))
	end
	return r
end
local function enfant(parent, nom)
	local d = parent:FindFirstChild(nom)
	if not d then
		d = Instance.new("Folder")
		d.Name, d.Parent = nom, parent
	end
	return d
end

local POSES = [[
@POSES@
]]
local MODULES = [[
@MODULES@
]]
-- Les ouvrages dépassent la taille d'un script de Studio : ils sont dans les modules voisins.
local OUVRAGES = { @MORCEAUX@ }
local REPERES = [[
@REPERES@
]]
-- Emprises (x0 z0 x1 z1) où un arbre posé à la main gênerait.
local EMPRISES = [[
@EMPRISES@
]]

local STYLES = {
	Lame = { { 146, 108, 70 }, Enum.Material.WoodPlanks },
	Rampe = { { 120, 88, 58 }, Enum.Material.WoodPlanks },
	Marche = { { 120, 88, 58 }, Enum.Material.WoodPlanks },
	Tronc = { { 106, 78, 52 }, Enum.Material.Wood },
	Pieu = { { 86, 64, 44 }, Enum.Material.Wood },
	Socle = { { 128, 138, 112 }, Enum.Material.Cobblestone },
	Garde = { { 112, 82, 54 }, Enum.Material.Wood },
	Main = { { 134, 100, 62 }, Enum.Material.Wood },
	Potelet = { { 100, 72, 48 }, Enum.Material.Wood },
	Lampe = { { 255, 182, 70 }, Enum.Material.Neon },
	Margelle = { { 128, 138, 112 }, Enum.Material.Cobblestone },
	Eau = { { 70, 150, 170 }, Enum.Material.Glass },
	Sentier = { { 118, 92, 62 }, Enum.Material.Ground },
}

local function piece(parent, nom, taille, cadre, couleur, matiere)
	local p = Instance.new("Part")
	p.Name, p.Anchored, p.Size, p.CFrame = nom, true, taille, cadre
	p.Color, p.Material = couleur, matiere
	p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
	p.Parent = parent
	return p
end
local function cadreDe(x, y, z, lacet, pente)
	return CFrame.new(x, y, z)
		* CFrame.Angles(0, math.rad(lacet), 0)
		* CFrame.Angles(math.rad(pente), 0, 0)
end

local function degager()
	local monde = Workspace:FindFirstChild("World")
	local bois = monde and monde:FindFirstChild("Vegetation")
	if not bois then
		return 0
	end
	local rects = lignes(EMPRISES)
	local cote = enfant(ServerStorage, "flc_ArbresDeplaces")
	local n = 0
	for _, m in bois:GetDescendants() do
		if m:IsA("Model") and m.Parent then
			local p = m:GetPivot().Position
			for _, r in rects do
				if
					p.X >= tonumber(r[1])
					and p.Z >= tonumber(r[2])
					and p.X <= tonumber(r[3])
					and p.Z <= tonumber(r[4])
				then
					local origine = Instance.new("ObjectValue")
					origine.Name, origine.Value, origine.Parent = "flc_origine", m.Parent, m
					m.Parent = cote
					n += 1
					break
				end
			end
		end
	end
	return n
end

function M.retirer()
	local carte = Workspace:FindFirstChild("Carte")
	local ville = carte and carte:FindFirstChild(NOM)
	if ville and ville:GetAttribute("flc") then
		ville:Destroy()
	end
	local cote = ServerStorage:FindFirstChild("flc_ArbresDeplaces")
	local n = 0
	if cote then
		for _, m in cote:GetChildren() do
			local origine = m:FindFirstChild("flc_origine")
			if origine and origine.Value then
				m.Parent = origine.Value
				origine:Destroy()
				n += 1
			end
		end
	end
	return `ville retirée, {n} arbres remis`
end

-- Étire une passerelle le long de son axe (kz) et en largeur (kx) : chaque pièce garde sa place relative.
local function etirer(m, kx, kz)
	local pivot = m:GetPivot()
	for _, q in m:GetDescendants() do
		if q:IsA("BasePart") then
			local rel = pivot:ToObjectSpace(q.CFrame)
			local taille = {}
			for i, axe in { rel.XVector, rel.YVector, rel.ZVector } do
				local t = ({ q.Size.X, q.Size.Y, q.Size.Z })[i]
				taille[i] = t * (math.abs(axe.X) * kx + math.abs(axe.Y) + math.abs(axe.Z) * kz)
			end
			local p = rel.Position
			q.Size = Vector3.new(taille[1], taille[2], taille[3])
			q.CFrame = pivot * (CFrame.new(p.X * kx, p.Y, p.Z * kz) * rel.Rotation)
		end
	end
end

function M.poser(reglages)
	reglages = reglages or {}
	local debut, fin = reglages.debut or 1, os.clock() + (reglages.secondes or 100)
	local bib = ServerStorage[BIB]
	local carte = enfant(Workspace, "Carte")
	local vieux = carte:FindFirstChild(NOM)
	if vieux and debut == 1 then
		if vieux:GetAttribute("flc") then
			vieux:Destroy()
		else -- pas posé par ce script : rangé, jamais détruit
			vieux.Parent = enfant(ServerStorage, "Anciens_batiments")
		end
	end
	local ville = enfant(carte, NOM)
	ville:SetAttribute("flc", true)
	local poses = string.split(string.gsub(POSES, "\n$", ""), "\n")
	local poseur = require(ServerStorage._Outils_carte.Poseur:Clone())
	local i = debut
	while i <= #poses do
		local bout = {}
		for k = i, math.min(i + 7, #poses) do
			table.insert(bout, poses[k])
		end
		poseur({ dossier = NOM, bib = BIB, poses = table.concat(bout, "\n") })
		i += #bout
		if os.clock() > fin and i <= #poses then
			return `à suivre : debut = {i} ({i - 1} poses sur {#poses})`
		end
	end

	-- Passerelles (modèles étirés), puis planchers, rampes, garde-corps, lampes, sentiers.
	for _, nom in { "Passerelles", "Ouvrages", "Reperes" } do
		if ville:FindFirstChild(nom) then
			ville[nom]:Destroy()
		end
	end
	local passerelles, ouvrages = enfant(ville, "Passerelles"), enfant(ville, "Ouvrages")
	for _, v in lignes(MODULES) do
		local n = {}
		for k = 2, 8 do
			n[k] = tonumber(v[k])
		end
		local m = bib[v[1]]:Clone()
		for _, nom in { "Points", "Portes" } do
			if m:FindFirstChild(nom) then
				m[nom]:Destroy()
			end
		end
		m.WorldPivot = CFrame.identity
		etirer(m, n[7], n[8])
		m:PivotTo(cadreDe(n[2], n[3], n[4], n[5], n[6]))
		m.Parent = passerelles
	end
	local pieces = {}
	for _, nom in OUVRAGES do
		for _, v in lignes(require(script.Parent[nom])) do
			table.insert(pieces, v)
		end
	end
	for k, v in pieces do
		local s, n = STYLES[v[1]], {}
		for j = 2, 9 do
			n[j] = tonumber(v[j])
		end
		local p = piece(
			ouvrages,
			v[1],
			Vector3.new(n[5], n[6], n[7]),
			cadreDe(n[2], n[3], n[4], n[8], n[9]),
			Color3.fromRGB(s[1][1], s[1][2], s[1][3]),
			s[2]
		)
		if v[1] == "Garde" then -- le mur arrête, la lisse et les potelets se voient
			p.Transparency, p.CastShadow = 1, false
		elseif v[1] == "Tronc" then
			p.Shape, p.CanCollide = Enum.PartType.Cylinder, false
			p.Size = Vector3.new(n[7], n[6], n[5])
			p.CFrame *= CFrame.Angles(0, math.rad(90), 0)
		elseif v[1] == "Sentier" or v[1] == "Main" or v[1] == "Eau" then
			p.CanCollide, p.CastShadow = false, false
		elseif v[1] == "Lampe" then
			p.CanCollide, p.CastShadow = false, false
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness, l.Parent = p.Color, 22, 1, p
		end
		if k % 400 == 0 then
			task.wait()
		end
	end
	local reperes = enfant(ville, "Reperes")
	for _, v in lignes(REPERES) do
		local p = piece(
			reperes,
			v[1],
			Vector3.one,
			cadreDe(tonumber(v[2]), tonumber(v[3]), tonumber(v[4]), tonumber(v[5]), 0),
			Color3.new(1, 1, 0),
			Enum.Material.SmoothPlastic
		)
		p.Transparency, p.CanCollide, p.CanQuery = 1, false, false
	end
	return `fini : {#poses} poses ; {degager()} arbres posés à la main mis de côté`
end

return M
"""


def ecrire_sorties(plan, poses, consoles, modules, pieces, reperes):
    l_poses = []
    for p in poses:
        l_poses.append(f"{p.nom} {p.x:.1f} {p.z:.1f} {p.lacet:g} y={p.y:.1f} sol=garder cle=flc_{p.n}")
    for nom, x, z, lacet, y, n, _ in consoles:  # origine au dessus du tablier
        l_poses.append(f"{nom} {x:.1f} {z:.1f} {lacet:g} y={y:.1f} sol=garder cle=flc_c{n}")
    l_mod = [" ".join([m[0], *map(n3, m[1:6]), *(f"{v:.3f}" for v in m[6:])]) for m in modules]
    l_pieces = [" ".join([q[0], *map(n3, q[1:])]) for q in pieces]
    l_rep = [" ".join([r[0], *map(n3, r[1:])]) for r in reperes]
    emprises = []
    for q in plan["planchers"]:
        xs, zs = [a for a, _ in q["forme"]], [b for _, b in q["forme"]]
        emprises.append(f"{min(xs) - 4} {min(zs) - 4} {max(xs) + 4} {max(zs) + 4}")
    for p in poses:
        c = np.array(p.emprise.coins())
        if not p.haut:
            emprises.append(" ".join(map(n3, (c[:, 0].min() - 3, c[:, 1].min() - 3, c[:, 0].max() + 3, c[:, 1].max() + 3))))
    morceaux, courant, taille = [], [], 0
    for ligne in l_pieces:
        if taille + len(ligne) > 150_000:
            morceaux.append(courant)
            courant, taille = [], 0
        courant.append(ligne)
        taille += len(ligne) + 1
    morceaux.append(courant)
    for vieux in fv.DOSSIER.glob("ouvrages_*.luau"):
        vieux.unlink()
    noms = [f"ouvrages_{k + 1}" for k in range(len(morceaux))]
    for nom, m in zip(noms, morceaux):
        fv.imp.ecrire(fv.DOSSIER / f"{nom}.luau", "-- Écrit par tools/carte/feuillancre_ville.py.\nreturn [[\n"
                      + "\n".join(m) + "\n]]\n")
    texte = LUAU.replace("@MORCEAUX@", ", ".join(f'"{n}"' for n in noms))
    for cle, v in (("@POSES@", l_poses), ("@MODULES@", l_mod), ("@REPERES@", l_rep),
                   ("@EMPRISES@", emprises)):
        texte = texte.replace(cle, "\n".join(v))
    fv.imp.ecrire(fv.DOSSIER / "poser.luau", texte)
    fv.imp.ecrire(fv.DOSSIER / "pose.json", json.dumps(
        {"poses": l_poses, "passerelles": l_mod, "pieces": l_pieces, "reperes": l_rep}, ensure_ascii=False, indent=0))
    empaqueter(["poser", *noms])


EMPAQUETER = """local fs, roblox, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
local dossier = roblox.Instance.new("Folder")
dossier.Name = "flc_pose"
for i = 3, #process.args do
	local m = roblox.Instance.new("ModuleScript")
	m.Name, m.Source, m.Parent = process.args[i], fs.readFile(`{process.args[1]}/{process.args[i]}.luau`), dossier
end
fs.writeFile(process.args[2], roblox.serializeModel({ dossier }))
"""


def empaqueter(noms):
    """art/export/envoi/pose/flc_ville.rbxm : un seul envoi, Studio y trouve le poseur et ses ouvrages."""
    sortie = fv.R / "art/export/envoi/pose/flc_ville.rbxm"
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "e.luau"
        f.write_text(EMPAQUETER, encoding="utf-8")
        subprocess.run(["lune", "run", str(f), str(fv.DOSSIER), str(sortie), *noms], check=True, cwd=fv.R)


def dessiner(plan, planchers, chemins, sentiers, poses, reperes, lumieres, sol, meubles):
    import matplotlib
    matplotlib.use("Agg")
    import matplotlib.pyplot as plt
    import numpy as np
    f, ax = plt.subplots(figsize=(18, 22))
    X0, X1, Z0, Z1 = fv.X0, fv.X1, fv.Z0, fv.Z1
    ax.imshow(sol, extent=(X0, X1, Z1, Z0), cmap="Greens_r", vmin=0, vmax=40)
    for nom, r in plan["rues"].items():
        if r["genre"] == "sentier" or r.get("exterieure"):
            a = np.array(r["axe"])
            ax.plot(a[:, 0], a[:, 1], color="#d8c7a0", lw=2, zorder=1)
    for p in poses:  # le sol d'abord, sous les planchers
        if not p.haut and not p.lot.get("tronc") and p.nom != "fleur_mere":
            ax.add_patch(plt.Polygon(p.emprise.coins(), color="#8a3c2c", zorder=2, lw=0))
    for p in planchers:
        for g in getattr(p["g"], "geoms", [p["g"]]):
            ax.add_patch(plt.Polygon(np.array(g.exterior.coords), color="#d9b779", zorder=3, lw=0, alpha=0.8))
            for trou in g.interiors:
                ax.add_patch(plt.Polygon(np.array(trou.coords), color="#38593c", zorder=3, lw=0))
        c = p["g"].representative_point()
        ax.text(c.x, c.y + 18, f"{p['y']:g}", fontsize=7, ha="center", zorder=9)
    for c in chemins:
        a = c["pts"]
        ax.plot(a[:, 0], a[:, 1], color="#e0771b" if c["genre"] == "rampe" else "#8c5a2b",
                lw=max(c["larg"] * 0.28, 1.5), zorder=4 if c["genre"] == "rampe" else 3.5, solid_capstyle="butt")
    for p in poses:
        if p.lot.get("tronc"):
            ax.add_patch(plt.Circle((p.x, p.z), 11, color="#4a3322", zorder=5))
        elif p.nom == "fleur_mere":
            ax.add_patch(plt.Circle((p.x, p.z), 18, color="#d2569a", zorder=5))
        elif p.haut:
            service = p.lot.get("service") or p.lot.get("unique")
            ax.add_patch(plt.Polygon(p.emprise.coins(), color="#7a4fa3" if service else "#2f6690", zorder=5, lw=0))
        if p.lot.get("service") or p.lot.get("titre"):
            ax.text(p.x, p.z, p.lot.get("titre", p.nom), fontsize=8, color="w", ha="center", zorder=10,
                    bbox=dict(boxstyle="round,pad=0.12", fc="#000000bb", lw=0))
        for a in p.acces:
            ax.plot(a["porte"][0], a["porte"][2], ".", color="#00e0ff", ms=3, zorder=8)
    ax.scatter([q[0] for q in lumieres], [q[2] for q in lumieres], s=9, c="#ffd040", zorder=7)
    for nom, x, y, z, _ in reperes:
        ax.plot(x, z, "*", color="#ff2020", ms=9, zorder=11)
        ax.text(x, z - 7, nom, fontsize=6.5, color="#900000", ha="center", zorder=11)
    ax.set_xlim(23990, 25200)
    ax.set_ylim(-7420, -8900)
    ax.set_aspect("equal")
    ax.set_title("Feuillancre, vue de dessus calculée (nord en haut). Brun clair : planchers (hauteur écrite) ; bleu : "
                 "maisons perchées ; rouge : maisons du sol ; violet : services ; orange : rampes ; brun : passerelles")
    f.savefig(fv.IMAGE, dpi=85, bbox_inches="tight")
