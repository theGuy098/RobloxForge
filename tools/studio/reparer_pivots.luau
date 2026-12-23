--!nocheck
-- Recale les pivots fautifs des gabarits de créatures rares (ReplicatedStorage.MonsterVisuals) sur le bord du
-- maillage de l'enfant, du côté du parent (centre de la zone de contact des deux pièces ; sans pièce parente, point
-- du maillage le plus proche de l'ancien pivot). Un pivot est fautif s'il est à plus de ECART × hauteur du maillage.
-- La pose de repos ne bouge pas : la pièce enfant reste en place, seuls C0 et C1 du Motor6D changent, autour d'un même
-- repère F' (C0' = P0⁻¹·F', C1' = P1⁻¹·F', donc P0·C0'·C1'⁻¹ = P1). Anciennes valeurs gardées dans les attributs
-- `C0_avant` et `C1_avant` du Motor6D (REVENIR = true les remet).
-- Usage dans Studio (mode Edit) : require(module)({ IDS = { "<id>", ... }, APPLIQUER = true }). Sans APPLIQUER :
-- simple diagnostic. Retourne une ligne par articulation : J|id|articulation|pivot avant|pivot après|distance maillage
-- (repère local du modèle, en studs) ; la table de correctifs de tools/monstres s'en déduit (pivots_correctifs.json).
return function(opt)
	local ECART = opt.ECART or 0.07
	local N = 6
	local sortie = {}
	local gabarits = game:GetService("ReplicatedStorage"):WaitForChild("MonsterVisuals")

	local function echant(p)
		local pts, h = {}, p.Size / 2
		for i = 0, N - 1 do
			for j = 0, N - 1 do
				for k = 0, N - 1 do
					local u =
						Vector3.new(i / (N - 1) * 2 - 1, j / (N - 1) * 2 - 1, k / (N - 1) * 2 - 1)
					table.insert(pts, p.CFrame:PointToWorldSpace(u * h))
				end
			end
		end
		return pts
	end
	local function plusProche(p, v) -- point de la boîte p le plus proche de v
		local l, h = p.CFrame:PointToObjectSpace(v), p.Size / 2
		local c = Vector3.new(
			math.clamp(l.X, -h.X, h.X),
			math.clamp(l.Y, -h.Y, h.Y),
			math.clamp(l.Z, -h.Z, h.Z)
		)
		return p.CFrame:PointToWorldSpace(c)
	end
	local function distMaillage(liste, v)
		local d = math.huge
		for _, p in liste do
			d = math.min(d, (plusProche(p, v) - v).Magnitude)
		end
		return d
	end
	local function articulation(nom)
		return string.match(nom, "__([^_]+.-)__") or nom
	end

	for _, id in opt.IDS do
		local m = gabarits:FindFirstChild(id)
		if not m then
			table.insert(sortie, "ABSENT|" .. id)
			continue
		end
		local repere = m:GetPivot()
		local _, taille = m:GetBoundingBox()
		local H = taille.Y
		local parArt = {}
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				local art = string.match(p.Name, "__([^_]+.-)__")
				if art then
					parArt[art] = parArt[art] or {}
					table.insert(parArt[art], p)
				end
			end
		end
		for _, mot in m:GetDescendants() do
			if mot:IsA("Motor6D") and mot.Part0 and mot.Part1 then
				if opt.REVENIR then
					local c0, c1 = mot:GetAttribute("C0_avant"), mot:GetAttribute("C1_avant")
					if c0 and c1 then
						mot.C0, mot.C1 = c0, c1
						mot:SetAttribute("C0_avant", nil)
						mot:SetAttribute("C1_avant", nil)
					end
				end
				local a0, a1 = articulation(mot.Part0.Name), articulation(mot.Part1.Name)
				local F = mot.Part0.CFrame * mot.C0
				local pivot = F.Position
				local enf, par = parArt[a1] or {}, parArt[a0] or {}
				local dmin = distMaillage(enf, pivot)
				local nouveau = pivot
				if #enf > 0 and dmin > ECART * H then
					local pe, pp = {}, {}
					for _, p in enf do
						for _, v in echant(p) do
							table.insert(pe, v)
						end
					end
					for _, p in par do
						for _, v in echant(p) do
							table.insert(pp, v)
						end
					end
					if #pp > 0 then
						local paires, best = {}, math.huge
						for _, a in pe do
							local dm = math.huge
							for _, b in pp do
								dm = math.min(dm, (a - b).Magnitude)
							end
							best = math.min(best, dm)
							table.insert(paires, { dm, a })
						end
						local c, n = Vector3.zero, 0
						for _, pr in paires do
							if pr[1] <= best + 0.03 * H then
								c += pr[2]
								n += 1
							end
						end
						nouveau = c / n
					else
						local meilleur, bd = pivot, math.huge
						for _, p in enf do
							local q = plusProche(p, pivot)
							if (q - pivot).Magnitude < bd then
								meilleur, bd = q, (q - pivot).Magnitude
							end
						end
						nouveau = meilleur
					end
					if opt.APPLIQUER and mot:GetAttribute("C0_avant") == nil then
						local Fn = CFrame.new(nouveau) * F.Rotation
						local p1 = mot.Part1.CFrame
						mot:SetAttribute("C0_avant", mot.C0)
						mot:SetAttribute("C1_avant", mot.C1)
						mot.C0 = mot.Part0.CFrame:ToObjectSpace(Fn)
						mot.C1 = p1:ToObjectSpace(Fn)
						local ecart = (mot.Part0.CFrame * mot.C0 * mot.C1:Inverse()).Position
							- p1.Position
						assert(
							ecart.Magnitude < 0.01,
							"pose de repos déplacée : " .. id .. " " .. a1
						)
					end
				end
				local lo, ln = repere:PointToObjectSpace(pivot), repere:PointToObjectSpace(nouveau)
				table.insert(
					sortie,
					string.format(
						"J|%s|%s|%.4f,%.4f,%.4f|%.4f,%.4f,%.4f|%.3f%s",
						id,
						a1,
						lo.X,
						lo.Y,
						lo.Z,
						ln.X,
						ln.Y,
						ln.Z,
						dmin / H,
						if (nouveau - pivot).Magnitude > 1e-6 then "|CORRIGE" else ""
					)
				)
			end
		end
	end
	return table.concat(sortie, "\n")
end
