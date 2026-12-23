--!nocheck
-- Diagnostic des pivots des gabarits de créatures rares (ReplicatedStorage.MonsterVisuals) : lecture seule.
-- Pour chaque Motor6D : distance du pivot aux maillages de l'enfant (en fraction de la hauteur) et pivot proposé
-- = centre de la zone de contact enfant/parent (points les plus proches). Usage : require(ce module)({ IDS = {...} }).
return function(opt)
	local sortie = {}
	local function print(...)
		table.insert(sortie, table.concat({ ... }, " "))
	end
	local RS = game:GetService("ReplicatedStorage")
	local gabarits = RS:WaitForChild("MonsterVisuals")
	local N = 6
	local function echant(p)
		local pts = {}
		local h = p.Size / 2
		for i = 0, N - 1 do
			for j = 0, N - 1 do
				for k = 0, N - 1 do
					local u = Vector3.new(i / (N - 1) * 2 - 1, j / (N - 1) * 2 - 1, k / (N - 1) * 2 - 1)
					table.insert(pts, p.CFrame:PointToWorldSpace(u * h))
				end
			end
		end
		return pts
	end
	local function distBoite(p, v)
		local l = p.CFrame:PointToObjectSpace(v)
		local h = p.Size / 2
		local d = Vector3.new(math.max(math.abs(l.X) - h.X, 0), math.max(math.abs(l.Y) - h.Y, 0), math.max(math.abs(l.Z) - h.Z, 0))
		return d.Magnitude
	end
	for _, id in opt.IDS do
		local m = gabarits:FindFirstChild(id)
		if not m then
			print(id, "ABSENT")
		else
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
			print("== " .. id .. " H=" .. string.format("%.2f", H))
			for _, mot in m:GetDescendants() do
				if mot:IsA("Motor6D") and mot.Part0 and mot.Part1 then
					local a0 = string.match(mot.Part0.Name, "__([^_]+.-)__") or mot.Part0.Name
					local a1 = string.match(mot.Part1.Name, "__([^_]+.-)__") or mot.Part1.Name
					local pivot = (mot.Part0.CFrame * mot.C0).Position
					local enf, par = parArt[a1] or {}, parArt[a0] or {}
					local dmin = math.huge
					for _, p in enf do
						dmin = math.min(dmin, distBoite(p, pivot))
					end
					local sel = ""
					-- zone de contact : paires de points enfant/parent les plus proches
					local best, paires = math.huge, {}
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
					for _, a in pe do
						local dm, bq = math.huge, nil
						for _, b in pp do
							local d = (a - b).Magnitude
							if d < dm then
								dm, bq = d, b
							end
						end
						if dm < best then
							best = dm
						end
						table.insert(paires, { dm, (a + bq) / 2 })
					end
					local c, n = Vector3.zero, 0
					for _, pr in paires do
						if pr[1] <= best + 0.03 * H then
							c += pr[2]
							n += 1
						end
					end
					local prop = if n > 0 then c / n else pivot
					print(string.format("%s: %s>%s dMaill=%.2f gap=%.2f pivot=(%.2f,%.2f,%.2f) prop=(%.2f,%.2f,%.2f) mv=%.2f%s", id, a0, a1, dmin / H, best / H, pivot.X, pivot.Y, pivot.Z, prop.X, prop.Y, prop.Z, (prop - pivot).Magnitude / H, if dmin / H > 0.07 then " FAUTIF" else ""))
				end
			end
		end
	end
	return table.concat(sortie, "\n")
end
