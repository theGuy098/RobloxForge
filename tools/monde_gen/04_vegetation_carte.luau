-- Remplace la végétation en formes simples (03_vegetation) par les vrais modèles de ReplicatedStorage.CarteVisuals.
-- À lancer en Edit (execute_luau) APRÈS 03_vegetation et tools/studio/installer_carte.luau. Graine fixe.
-- Un arbre sur trois est conservé (poids : pas de streaming, les modèles font 5 000 à 15 000 triangles).
local RS = game.ReplicatedStorage.CarteVisuals
local World = workspace.World
local old = World:FindFirstChild("Vegetation")
if not old then return "Vegetation absente" end
local rng = Random.new(11)
local rp = RaycastParams.new(); rp.FilterType = Enum.RaycastFilterType.Include; rp.FilterDescendantsInstances = {workspace.Terrain}
local function ground(x, z) local h = workspace:Raycast(Vector3.new(x, 600, z), Vector3.new(0, -800, 0), rp) return h and h.Position end
local function pick(list) return list[rng:NextInteger(1, #list)] end
local function names(dom, prefixes)
	local r = {}
	for _, m in ipairs(RS[dom]:GetChildren()) do
		for _, p in ipairs(prefixes) do if m.Name:find("^" .. p) then r[#r+1] = m break end end
	end
	return r
end
local feuillus = {}
for _, m in ipairs(names("arbres_a", {"Arbre_frene", "Arbre_marronnier", "Arbre_noyer", "Arbre_orme", "Arbre_saule"})) do feuillus[#feuillus+1] = m end
for _, m in ipairs(names("arbres_d", {"Arbre_aulne", "Arbre_charme", "Arbre_chataignier", "Arbre_erable", "Arbre_noisetier"})) do feuillus[#feuillus+1] = m end
local coniferes = {}
for _, m in ipairs(names("arbres_b", {"Arbre_pin_noir", "Arbre_if", "Arbre_pin_cembro", "Arbre_cedre"})) do coniferes[#coniferes+1] = m end
for _, m in ipairs(names("arbres_d", {"Arbre_epicea", "Arbre_pin_noir_v2"})) do coniferes[#coniferes+1] = m end
local buissons = {}
for _, dom in ipairs({"buissons_a", "buissons_c"}) do for _, m in ipairs(RS[dom]:GetChildren()) do buissons[#buissons+1] = m end end
local gros, moyens, petits = {}, {}, {}
for _, m in ipairs(RS.rochers:GetChildren()) do
	if m.Name:find("^rocher_gros") or m.Name:find("^menhir") or m.Name:find("^dalles") then gros[#gros+1] = m
	elseif m.Name:find("^rocher_moyen") or m.Name:find("^eboulis") then moyens[#moyens+1] = m
	elseif m.Name:find("^rocher_petit") then petits[#petits+1] = m end
end

local new = Instance.new("Folder"); new.Name = "VegetationCarte"
local function place(tpl, pos, smin, smax)
	local m = tpl:Clone()
	m:ScaleTo(rng:NextNumber(smin, smax))
	m:PivotTo(CFrame.new(pos) * CFrame.Angles(0, rng:NextNumber(0, math.pi * 2), 0))
	for _, p in ipairs(m:GetChildren()) do
		if p:IsA("BasePart") then
			local r = p:GetAttribute("Role") or ""
			p.CanCollide = (r == "Trunk" or r == "Rock" or r == "RockB" or r == "Stone")
			if p.CanCollide then p.CollisionFidelity = Enum.CollisionFidelity.Box end
			p.CanQuery = p.CanCollide
		end
	end
	m.Parent = new
	return m
end
local nF, nC, nB, nR, i = 0, 0, 0, 0, 0
for _, o in ipairs(old:GetChildren()) do
	i += 1
	if o:IsA("Model") and (o.Name == "Feuillu" or o.Name == "Sapin") then
		if i % 3 == 0 then
			local cf = o:GetBoundingBox()
			local g = ground(cf.Position.X, cf.Position.Z)
			if g then
				if o.Name == "Sapin" then place(pick(coniferes), g, 0.8, 1.15) nC += 1 else place(pick(feuillus), g, 0.8, 1.15) nF += 1 end
			end
		end
	elseif o:IsA("BasePart") then
		if o.Material == Enum.Material.Slate then
			local g = ground(o.Position.X, o.Position.Z)
			if g then
				local s = o.Size.Magnitude
				place(s > 6 and pick(gros) or (s > 3.5 and pick(moyens) or pick(petits)), g - Vector3.new(0, 0.3, 0), 0.9, 1.4) nR += 1
			end
		elseif o.Material == Enum.Material.Grass and i % 2 == 0 then
			local g = ground(o.Position.X, o.Position.Z)
			if g then place(pick(buissons), g, 0.9, 1.5) nB += 1 end
		end
	end
	if i % 100 == 0 then task.wait() end
end
old:Destroy()
new.Name = "Vegetation"
new.Parent = World
return string.format("feuillus=%d coniferes=%d buissons=%d rochers=%d total=%d", nF, nC, nB, nR, #new:GetChildren())
