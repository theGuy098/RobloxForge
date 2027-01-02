"""Écriture de la pose des entrées de donjon (docs/plans_villes/entrees/) et de art/export/envoi/pose/ent_entrees.rbxm."""
import json
import pathlib
import subprocess
import tempfile

import ent_ville as ev

LUAU = r"""-- Écrit par tools/carte/ent_ville.py : ne pas retoucher à la main. Aucun terrain modifié (sol=garder).
-- En Edit, après la Fabrique (bib = "ModelesEntrees"). Relançable et réversible, une entrée à la fois ou toutes.
--   local M = require(ent_pose.poser)  -- ce fichier en ModuleScript, ses modules « donnees_<clé> » à côté (ent_entrees.rbxm)
--   M.poser()                          -- toutes ; M.poser("sylve") pour une seule
--   M.retirer() ou M.retirer("sylve")
local Workspace, ServerStorage = game:GetService("Workspace"), game:GetService("ServerStorage")
local M = {}
local BIB, NOM = "ModelesEntrees", "Entrees"

local STYLES = {
	Dalle = { { 150, 142, 128 }, Enum.Material.Cobblestone },
	Bordure = { { 110, 104, 96 }, Enum.Material.Slate },
	Marche = { { 140, 132, 120 }, Enum.Material.Cobblestone },
	Pilier = { { 100, 96, 90 }, Enum.Material.Slate },
	Flamme = { { 255, 170, 60 }, Enum.Material.Neon },
	Banc = { { 130, 92, 60 }, Enum.Material.WoodPlanks },
	Pied = { { 96, 70, 48 }, Enum.Material.Wood },
	Poteau = { { 90, 64, 42 }, Enum.Material.Wood },
	Panneau = { { 120, 86, 54 }, Enum.Material.WoodPlanks },
	Fut = { { 88, 82, 76 }, Enum.Material.Slate },
	Vasque = { { 60, 56, 52 }, Enum.Material.Metal },
	Feu = { { 255, 150, 40 }, Enum.Material.Neon },
	Sentier = { { 122, 96, 64 }, Enum.Material.Ground },
	Piquet = { { 86, 62, 42 }, Enum.Material.Wood },
	Lanterne = { { 255, 200, 90 }, Enum.Material.Neon },
}
local SANS_COLLISION = { Sentier = true, Flamme = true, Feu = true, Lanterne = true }

local function lignes(t, sep)
	local r = {}
	for ligne in string.gmatch(t, "[^\n]+") do
		table.insert(r, string.split(ligne, sep or " "))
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
local function cadreDe(x, y, z, lacet, pente)
	return CFrame.new(x, y, z)
		* CFrame.Angles(0, math.rad(lacet), 0)
		* CFrame.Angles(math.rad(pente), 0, 0)
end

local function texte(face, cadre, contenu, y, h, couleur)
	local gui = cadre:FindFirstChild(face.Name) :: SurfaceGui?
	if not gui then
		local g = Instance.new("SurfaceGui")
		g.Name, g.Face, g.Adornee, g.Parent = face.Name, face, cadre, cadre
		g.SizingMode, g.PixelsPerStud = Enum.SurfaceGuiSizingMode.PixelsPerStud, 40
		gui = g
	end
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency, t.TextScaled, t.Font = 1, true, Enum.Font.GothamBold
	t.Size, t.Position = UDim2.fromScale(0.94, h), UDim2.fromScale(0.03, y)
	t.Text, t.TextColor3, t.Parent = contenu, couleur, gui
end

function M.retirer(cle)
	local carte = Workspace:FindFirstChild("Carte")
	local dossier = carte and carte:FindFirstChild(NOM)
	local n = 0
	if dossier then
		for _, d in dossier:GetChildren() do
			if d:GetAttribute("ent") and (cle == nil or d.Name == cle) then
				d:Destroy()
				n += 1
			end
		end
	end
	local cote = ServerStorage:FindFirstChild("ent_ArbresDeplaces")
	if cote then
		for _, m in cote:GetChildren() do
			local origine = m:FindFirstChild("ent_origine")
			local de = m:GetAttribute("ent_cle")
			if origine and origine.Value and (cle == nil or de == cle) then
				m.Parent = origine.Value
				origine:Destroy()
			end
		end
	end
	return `{n} entrée(s) retirée(s)`
end

-- Arbres posés à la main sur l'emprise : mis de côté, jamais détruits.
local function degager(cle, cercles, trace)
	local monde = Workspace:FindFirstChild("World")
	local bois = monde and monde:FindFirstChild("Vegetation")
	if not bois then
		return
	end
	local cote = enfant(ServerStorage, "ent_ArbresDeplaces")
	for _, m in bois:GetDescendants() do
		if m:IsA("Model") and m.Parent then
			local p = m:GetPivot().Position
			local gene = false
			for _, c in cercles do
				if (Vector2.new(p.X, p.Z) - Vector2.new(c[1], c[2])).Magnitude < c[3] then
					gene = true
					break
				end
			end
			if not gene then
				for _, s in trace do
					if math.abs(p.X - s[1]) < 10 and math.abs(p.Z - s[2]) < 10 then
						gene = true
						break
					end
				end
			end
			if gene then
				local origine = Instance.new("ObjectValue")
				origine.Name, origine.Value, origine.Parent = "ent_origine", m.Parent, m
				m:SetAttribute("ent_cle", cle)
				m.Parent = cote
			end
		end
	end
end

function M.poser(seule)
	local donnees = {}
	for _, m in script.Parent:GetChildren() do
		local cle = string.match(m.Name, "^donnees_(%a+)$")
		if cle then
			donnees[cle] = require(m)
		end
	end
	local poseur = require(ServerStorage._Outils_carte.Poseur:Clone())
	local carte = enfant(Workspace, "Carte")
	local racine = enfant(carte, NOM)
	local faits = 0
	for cle, e in donnees do
		if seule and cle ~= seule then
			continue
		end
		M.retirer(cle)
		local d = enfant(racine, cle)
		d:SetAttribute("ent", true)
		poseur({ dossier = `{NOM}.{cle}`, bib = BIB, poses = e.poses })
		local pieces = enfant(d, "Ouvrages")
		local trace = {}
		for k, v in lignes(e.pieces) do
			local s, n = STYLES[v[1]], {}
			for j = 2, 9 do
				n[j] = tonumber(v[j])
			end
			local p = Instance.new("Part")
			p.Name, p.Anchored, p.Size = v[1], true, Vector3.new(n[5], n[6], n[7])
			p.CFrame = cadreDe(n[2], n[3], n[4], n[8], n[9])
			p.Color, p.Material = Color3.fromRGB(s[1][1], s[1][2], s[1][3]), s[2]
			p.TopSurface, p.BottomSurface = Enum.SurfaceType.Smooth, Enum.SurfaceType.Smooth
			if SANS_COLLISION[v[1]] then
				p.CanCollide, p.CastShadow = false, false
			end
			if v[1] == "Sentier" then
				table.insert(trace, { n[2], n[4] })
			end
			p.Parent = pieces
			if k % 400 == 0 then
				task.wait()
			end
		end
		for _, v in lignes(e.lampes) do
			local a = Instance.new("Part")
			a.Name, a.Anchored, a.Size = "Lumiere", true, Vector3.one
			a.Transparency, a.CanCollide, a.CanQuery = 1, false, false
			a.Position = Vector3.new(tonumber(v[1]), tonumber(v[2]), tonumber(v[3]))
			local l = Instance.new("PointLight")
			l.Color, l.Range, l.Brightness = Color3.fromRGB(255, 180, 90), tonumber(v[4]), 1.4
			l.Parent, a.Parent = a, pieces
		end
		for _, v in lignes(e.panneaux, "|") do
			-- La planche est la pièce « Panneau » posée au même point : les textes vont sur ses deux faces.
			local ici = Vector3.new(tonumber(v[1]), tonumber(v[2]), tonumber(v[3]))
			for _, p in pieces:GetChildren() do
				if p.Name == "Panneau" and (p.Position - ici).Magnitude < 0.5 then
					for _, face in { Enum.NormalId.Back, Enum.NormalId.Front } do
						texte(face, p, v[4], 0.03, 0.3, Color3.fromRGB(255, 236, 190))
						texte(face, p, v[5], 0.34, 0.24, Color3.fromRGB(255, 255, 255))
						texte(face, p, v[6], 0.62, 0.17, Color3.fromRGB(240, 220, 180))
						texte(face, p, v[7], 0.8, 0.17, Color3.fromRGB(225, 225, 225))
					end
				end
			end
		end
		if e.fumee then
			local f = Instance.new("Part")
			f.Name, f.Anchored, f.Size = "Fumee", true, Vector3.new(6, 1, 6)
			f.Transparency, f.CanCollide, f.CanQuery = 1, false, false
			f.Position = Vector3.new(e.fumee[1], e.fumee[2], e.fumee[3])
			local s = Instance.new("Smoke")
			s.Size, s.RiseVelocity, s.Opacity = 40, 24, 0.35
			s.Color, s.Parent, f.Parent = Color3.fromRGB(90, 70, 64), f, pieces
		end
		degager(cle, e.cercles, trace)
		faits += 1
	end
	return `fini : {faits} entrée(s)`
end

return M
"""

EMPAQUETER = """local fs, roblox, process = require("@lune/fs"), require("@lune/roblox"), require("@lune/process")
local dossier = roblox.Instance.new("Folder")
dossier.Name = "ent_pose"
for i = 3, #process.args do
	local m = roblox.Instance.new("ModuleScript")
	m.Name, m.Source, m.Parent = process.args[i], fs.readFile(`{process.args[1]}/{process.args[i]}.luau`), dossier
end
fs.writeFile(process.args[2], roblox.serializeModel({ dossier }))
"""


def lignes_site(e):
    poses = [f"{o['nom']} {o['x']:.1f} {o['z']:.1f} {o['lacet']:g} y={o['y']:.1f} sol=garder cle=ent_{e['cle']}_{k}"
             for k, o in enumerate(e["objets"], 1)]
    pieces = [" ".join([p[0], *(f"{v:.1f}" for v in p[1:])]) for p in e["pieces"]]
    lampes = [" ".join(f"{v:.1f}" for v in q) for q in e["lampes"]]
    return poses, pieces, lampes


def ecrire(entrees):
    ev.DOSSIER.mkdir(parents=True, exist_ok=True)
    brut, noms, total = {}, [], 0
    for e in entrees:
        poses, pieces, lampes = lignes_site(e)
        cercles = [(o["x"], o["z"], min(0.5 * max(float(o["f"][..., 0].max() - o["f"][..., 0].min()),
                                                 float(o["f"][..., 2].max() - o["f"][..., 2].min())), 400.0))
                   for o in e["objets"]]
        cercles.append((float(e["centre"][0]), float(e["centre"][1]), 28.0))
        brut[e["cle"]] = {"id": e["id"], "poses": poses, "pieces": pieces, "lampes": lampes,
                          "panneaux": e["panneaux"], "attente": [round(float(e["centre"][0])),
                                                                 round(float(e["centre"][1]))]}
        fumee = "" if not e["fumee"] else "\tfumee = { %.1f, %.1f, %.1f },\n" % e["fumee"]
        texte = ("-- Écrit par tools/carte/ent_ville.py.\nreturn {\n" + fumee + "\tcercles = { "
                 + ", ".join("{ %.0f, %.0f, %.0f }" % c for c in cercles) + " },\n"
                 + "".join(f"\t{k} = [[\n" + "\n".join(v) + "\n]],\n" for k, v in
                           (("poses", poses), ("pieces", pieces), ("lampes", lampes),
                            ("panneaux", e["panneaux"]))) + "}\n")
        if len(texte) > 195_000:
            raise SystemExit(f"donnees_{e['cle']} : {len(texte)} caractères, trop long pour un script de Studio")
        ev.imp.ecrire(ev.DOSSIER / f"donnees_{e['cle']}.luau", texte)
        noms.append(f"donnees_{e['cle']}")
        total += len(texte)
    ev.imp.ecrire(ev.DOSSIER / "poser.luau", LUAU)
    ev.imp.ecrire(ev.DOSSIER / "pose.json", json.dumps(brut, ensure_ascii=False, indent=0))
    subprocess.run(["stylua", str(ev.DOSSIER)], check=True, cwd=ev.R, stdin=subprocess.DEVNULL)
    sortie = ev.R / "art/export/envoi/pose/ent_entrees.rbxm"
    sortie.parent.mkdir(parents=True, exist_ok=True)
    with tempfile.TemporaryDirectory() as t:
        f = pathlib.Path(t) / "e.luau"
        f.write_text(EMPAQUETER, encoding="utf-8")
        subprocess.run(["lune", "run", str(f), str(ev.DOSSIER), str(sortie), "poser", *noms], check=True,
                       cwd=ev.R, stdin=subprocess.DEVNULL, timeout=120)
    print(f"{len(noms)} modules de données, {total} caractères")
