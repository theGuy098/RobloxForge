--!nocheck
-- Planche de contrôle des animations de monstres, en Edit (Transform est sans effet hors Play).
-- Usage dans Studio (execute_luau, Edit, avec le verrou) : coller ce fichier dans un ModuleScript de ServerStorage puis
--   require(module:Clone())({ IDS = { "gelatin" } })      -- UNE espèce par appel : plusieurs coupent la liaison Studio
--   require(module:Clone())({ DETRUIRE = true })          -- retire la scène et le dossier de code cloné
-- Options : COTE (-1 ou 1, côté de la caméra 3/4), PREPARATION (s, 0,3), EPS (écart toléré entre pièces, 0,2),
-- RAPPROCHE (true : les espèces côte à côte au lieu de 400 studs d'écart, pour une seule capture), SUIVRE (liste
-- d'articulations dont on veut le déplacement maximal par pose : « suivi », 0,00 = elles restent en place).
-- 7 clones en grille (rangée 1 : repos, marche A, marche B, annonce ; rangée 2 : frappe, touché, mort) à x = (i - 1) * 400,
-- Y = 800. Cinématique directe : cibles calculées d'abord par parcours des Motor6D (Part1 = Part0 * C0 * Transform *
-- C1^-1), pièces ANCRÉES (sinon les Weld ramènent les pièces à leur place), puis BulkMoveTo.
-- Par pose : écart au sol, hauteur, correction de contact (ModelAnimator.colle), mv = déplacement maximal d'une pièce
-- (part de la hauteur, repère du tronc), et DETACHE = pièces séparées du tronc par plus de EPS dans la pose et pas au
-- repos (SAT sur les boîtes orientées). Au repos : « pivot loin du maillage » = articulation dont le pivot est à plus de
-- 7 % de la hauteur de ses maillages (elle les fait voyager), « repos hors tronc » = pièces déjà détachées au repos.
-- Le code des poses et le catalogue sont clonés dans ServerStorage._Test_animations_premium_code : pas de cache.
return function(cfg)
	local IDS = cfg.IDS or { "gelatin" }
	local PREPARATION = cfg.PREPARATION or 0.3
	local EPS = cfg.EPS or 0.2
	local Y0 = 800
	local curseur = 0
	local RS = game:GetService("ReplicatedStorage")
	local Shared = RS.Shared
	local function nettoyer()
		local old = workspace:FindFirstChild("_Test_animations_premium")
		if old then
			old:Destroy()
		end
		local tmp = game:GetService("ServerStorage"):FindFirstChild("_Test_animations_premium_code")
		if tmp then
			tmp:Destroy()
		end
	end
	nettoyer()
	if cfg.DETRUIRE then
		return "detruit"
	end
	local tmp = Instance.new("Folder")
	tmp.Name = "_Test_animations_premium_code"
	tmp.Parent = game:GetService("ServerStorage")
	local logic, data = Instance.new("Folder"), Instance.new("Folder")
	logic.Name, data.Name = "logic", "data"
	logic.Parent, data.Parent = tmp, tmp
	Shared.logic.monstres:Clone().Parent = logic
	Shared.data.monstres:Clone().Parent = data
	Shared.data.WildlifeData:Clone().Parent = data
	local Poses = require(logic.monstres.Poses)
	local Styles = require(logic.monstres.Styles)
	local Catalogue = require(data.monstres.catalogue)
	local Performance = require(data.monstres.performance)
	local src = game.StarterPlayer.StarterPlayerScripts.Client.controllers.ModelAnimator
	local copie = src:Clone()
	copie.Parent = src.Parent
	local ModelAnimator = require(copie)
	copie:Destroy()
	local mv = RS.MonsterVisuals
	local root = Instance.new("Folder")
	root.Name = "_Test_animations_premium"
	root.Parent = workspace

	local function resoudre(model)
		local cibles = { [model.PrimaryPart] = model.PrimaryPart.CFrame }
		local joints = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		for _, d in model:GetDescendants() do
			if d:IsA("JointInstance") and d.Part0 and d.Part1 then
				table.insert(joints, d)
			end
		end
		local progres = true
		while progres do
			progres = false
			for _, j in joints do
				local p0, p1 = j.Part0, j.Part1
				if cibles[p0] and not cibles[p1] then
					local tr = if j:IsA("Motor6D") then j.Transform else CFrame.identity
					cibles[p1] = cibles[p0] * j.C0 * tr * j.C1:Inverse()
					progres = true
				end
			end
		end
		local parts, cfs = {}, {}
		for p, cf in cibles do
			table.insert(parts, p)
			table.insert(cfs, cf)
		end
		workspace:BulkMoveTo(parts, cfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local function demiY(part)
		local cf, s = part.CFrame, part.Size
		return (
			math.abs(cf.RightVector.Y) * s.X
			+ math.abs(cf.UpVector.Y) * s.Y
			+ math.abs(cf.LookVector.Y) * s.Z
		) / 2
	end
	local function mesure(model)
		local mini, maxi, nom = math.huge, -math.huge, ""
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				local d = demiY(part)
				if part.Position.Y - d < mini then
					mini, nom = part.Position.Y - d, part.Name:match("__(.-)__") or part.Name
				end
				maxi = math.max(maxi, part.Position.Y + d)
			end
		end
		return mini - Y0, maxi - Y0, nom
	end
	-- Pièces visibles hors de la plus grande composante connexe (deux boîtes se touchent à EPS près).
	local function detachees(model)
		local parts, index = {}, {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				table.insert(parts, d)
				index[d] = #parts
			end
		end
		local parent = {}
		for i = 1, #parts do
			parent[i] = i
		end
		local function trouve(i)
			while parent[i] ~= i do
				parent[i] = parent[parent[i]]
				i = parent[i]
			end
			return i
		end
		local function touche(a, b)
			local ca, cb = a.CFrame, b.CFrame
			local t = cb.Position - ca.Position
			local ha, hb = a.Size / 2 + Vector3.one * EPS, b.Size / 2
			if t.Magnitude > ha.Magnitude + hb.Magnitude then
				return false
			end
			local A = { ca.RightVector, ca.UpVector, ca.LookVector }
			local B = { cb.RightVector, cb.UpVector, cb.LookVector }
			local function separe(ax)
				if ax.Magnitude < 1e-4 then
					return false
				end
				ax = ax.Unit
				local ra = math.abs(ax:Dot(A[1])) * ha.X
					+ math.abs(ax:Dot(A[2])) * ha.Y
					+ math.abs(ax:Dot(A[3])) * ha.Z
				local rb = math.abs(ax:Dot(B[1])) * hb.X
					+ math.abs(ax:Dot(B[2])) * hb.Y
					+ math.abs(ax:Dot(B[3])) * hb.Z
				return math.abs(t:Dot(ax)) > ra + rb
			end
			for i = 1, 3 do
				if separe(A[i]) or separe(B[i]) then
					return false
				end
				for j = 1, 3 do
					if separe(A[i]:Cross(B[j])) then
						return false
					end
				end
			end
			return true
		end
		for i, p in parts do
			for j, q in parts do
				if j > i and touche(p, q) then
					parent[trouve(i)] = trouve(j)
				end
			end
		end
		local taille, plus = {}, 0
		for i = 1, #parts do
			local r = trouve(i)
			taille[r] = (taille[r] or 0) + 1
			if taille[r] > (taille[plus] or 0) then
				plus = r
			end
		end
		local set = {}
		for i, p in parts do
			if trouve(i) ~= plus then
				set[p.Name:match("__(.-)__") or p.Name] = true
			end
		end
		return set
	end
	-- Articulations dont le pivot est loin de leurs maillages (au repos).
	local function pivotsLoin(model, H)
		local r = {}
		for _, j in model:GetDescendants() do
			if j:IsA("Motor6D") and j.Part0 and j.Part1 then
				local pt = (j.Part0.CFrame * j.C0).Position
				local mini = math.huge
				for _, p in model:GetDescendants() do
					if
						p:IsA("BasePart")
						and p.Transparency < 1
						and p.Name:find("__" .. j.Part1.Name .. "__", 1, true)
					then
						local l = p.CFrame:PointToObjectSpace(pt)
						local q = Vector3.new(
							math.max(math.abs(l.X) - p.Size.X / 2, 0),
							math.max(math.abs(l.Y) - p.Size.Y / 2, 0),
							math.max(math.abs(l.Z) - p.Size.Z / 2, 0)
						)
						mini = math.min(mini, q.Magnitude)
					end
				end
				if mini < math.huge and mini > 0.07 * H then
					table.insert(r, string.format("%s:%.2f", j.Part1.Name, mini))
				end
			end
		end
		table.sort(r)
		return r
	end

	local NOMS = { "repos", "marcheA", "marcheB", "annonce", "frappe", "touche", "mort" }
	local lignes = {}
	for i, id in IDS do
		local def = Catalogue[id]
		local animParams = Styles.animParams(def, Styles.pour(id, id))
		local duree = PREPARATION + 0.25
		local base = { etat = "idle", depuisEtat = 5, horloge = 1.2, cycles = 0, vitesse = 0 }
		local function entree(extra)
			local e = table.clone(base)
			for k, v in extra do
				e[k] = v
			end
			return e
		end
		local function attaque(depuis)
			return {
				genre = "m1",
				depuis = depuis,
				preparation = PREPARATION,
				duree = duree,
				numero = 1,
			}
		end
		local cas = {
			entree({}),
			entree({ etat = "walk", vitesse = def.vitesseMarche, cycles = 0.25 }),
			entree({ etat = "walk", vitesse = def.vitesseMarche, cycles = 0.75 }),
			entree({ attaque = attaque(PREPARATION * 0.6) }),
			entree({ attaque = attaque(PREPARATION + 0.03) }),
			entree({ reaction = { depuis = 0.12, numero = 1 } }),
			entree({ mort = Performance.mort }),
		}
		local rest = mv[id]:Clone()
		local ext = rest:GetExtentsSize()
		rest:Destroy()
		local pas = math.max(ext.X, ext.Z, ext.Y * 0.8) * 1.35 + 0.8
		local x0 = if cfg.RAPPROCHE then curseur else (i - 1) * 400
		curseur += pas * 4.4
		local sol = Instance.new("Part")
		sol.Anchored, sol.Size = true, Vector3.new(pas * 5 + 10, 1, pas * 3 + 10)
		sol.Position = Vector3.new(x0 + pas * 1.5, Y0 - 0.5, pas * 0.5)
		sol.Color, sol.Material = Color3.fromRGB(150, 165, 130), Enum.Material.Grass
		sol.Parent = root
		local pire = 0
		local detail = {}
		local reposDet = {}
		local reposLoc = {}
		for k, e in cas do
			local model = mv[id]:Clone()
			model.Parent = root
			for _, d in model:GetDescendants() do
				if d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			local rig = ModelAnimator.new(model)
			local choix = Poses.choisir(def.morphotype, e)
			local params = Poses.params(def.morphotype, animParams, 0)
			params.duree = choix.duree
			local pose, ech = Poses.compute(def.morphotype, choix.anim, choix.t, params)
			local col, ran = (k - 1) % 4, math.floor((k - 1) / 4)
			local cf = CFrame.new(x0 + col * pas, Y0, ran * pas * 1.15)
			rig.correction = 0
			local descendre = def.morphotype ~= "Volant" and def.morphotype ~= "Flottant"
			for _ = 1, 8 do
				ModelAnimator.apply(rig, cf, pose, ech)
				resoudre(model)
				ModelAnimator.colle(rig, Y0, descendre, true)
			end
			ModelAnimator.apply(rig, cf, pose, ech)
			resoudre(model)
			local bas, haut, nom = mesure(model)
			pire = math.max(pire, math.abs(bas))
			local det = detachees(model)
			local loc, mx, nm, suivi = {}, 0, "", 0
			for _, part in model:GetDescendants() do
				if part:IsA("BasePart") and part.Transparency < 1 then
					loc[part.Name] = model.PrimaryPart.CFrame:PointToObjectSpace(part.Position)
				end
			end
			if k == 1 then
				reposLoc = loc
			else
				for n, v in loc do
					local r0 = reposLoc[n]
					if r0 then
						local d = (v - r0).Magnitude / ext.Y
						if d > mx then
							mx, nm = d, (n:match("__(.-)__") or n)
						end
						if cfg.SUIVRE and table.find(cfg.SUIVRE, n:match("__(.-)__") or "") then
							suivi = math.max(suivi, d)
						end
					end
				end
			end
			local nouveaux = {}
			if k == 1 then
				reposDet = det
				local pl = pivotsLoin(model, ext.Y)
				if #pl > 0 then
					table.insert(
						nouveaux,
						"(pivot loin du maillage "
							.. table.concat(pl, ",", 1, math.min(5, #pl))
							.. ")"
					)
				end
				local c, noms = 0, {}
				for n in det do
					c += 1
					table.insert(noms, n)
				end
				table.sort(noms)
				if c > 0 then
					table.insert(
						nouveaux,
						"(repos hors tronc "
							.. c
							.. ":"
							.. table.concat(noms, ",", 1, math.min(3, c))
							.. ")"
					)
				end
			else
				for n in det do
					if not reposDet[n] then
						table.insert(nouveaux, n)
					end
				end
				table.sort(nouveaux)
			end
			table.insert(
				detail,
				string.format(
					"%s[%s sol%+.2f h%.2f %s corr%+.2f mv%.2f/%s%s%s]",
					NOMS[k],
					choix.anim,
					bas,
					haut,
					nom,
					rig.correction,
					mx,
					nm,
					if cfg.SUIVRE then string.format(" suivi%.3f", suivi) else "",
					if #nouveaux > 0
						then " DETACHE:" .. table.concat(nouveaux, ",", 1, math.min(4, #nouveaux))
						else ""
				)
			)
		end
		local D = pas * 2.4
		local cote = cfg.COTE or -1
		local cx, cz = x0 + pas * 1.5, pas * 0.6
		table.insert(
			lignes,
			string.format(
				"== %s %s H=%.2f pas=%.1f ecart max %.2f allure=%s style=%s\n   cam [%.1f, %.1f, %.1f] regarde [%.1f, %.1f, %.1f]\n   %s",
				id,
				def.morphotype,
				ext.Y,
				pas,
				pire,
				tostring(animParams.allure),
				tostring(animParams.style),
				cx + cote * D * 0.3,
				Y0 + ext.Y * 1.1 + D * 0.2,
				cz - D * 0.85,
				cx,
				Y0 + ext.Y * 0.4,
				cz,
				table.concat(detail, " ")
			)
		)
	end
	return table.concat(lignes, "\n")
end
