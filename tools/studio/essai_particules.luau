--!nocheck
-- Banc d'essai des particules de combat (agent « particules »), à lancer en Edit via execute_luau.
-- Reconstitue dans Studio les styles de FxParticles (mêmes textures moteur, mêmes courbes de taille et de
-- transparence) avec l'ancienne courbe de couleur (2 couleurs) à gauche et la nouvelle (3 couleurs) à droite.
-- LIMITE CONSTATÉE : en Edit, Emit() ne montre que la naissance des particules (position, taille et couleur de départ figées,
-- aucune évolution ni déplacement). Les courbes se vérifient donc en jeu ; voir aussi la bande d'échantillons de courbes.
-- Relançable sans doublon : le dossier _Test_particules est détruit puis recréé. `Cleanup()` le détruit.
-- Usage : EFFECT = "dagues" | "masses" | "feu" | "damnes" avant de lancer ; CLEANUP = true pour tout retirer.
local Workspace = game:GetService("Workspace")
local TOP = 2000 -- hauteur d'essai, loin du monde
local NAME = "_Test_particules"

local old = Workspace:FindFirstChild(NAME)
if old then
	old:Destroy()
end
if CLEANUP then
	return "nettoyé"
end

local PATH = "rbxasset://textures/particles/"
local folder = Instance.new("Folder")
folder.Name = NAME
folder.Parent = Workspace

local function plate(color, x, z, w, d)
	local p = Instance.new("Part")
	p.Anchored = true
	p.Size = Vector3.new(w, 1, d)
	p.Position = Vector3.new(x, TOP - 0.5, z)
	p.Color = color
	p.Material = Enum.Material.Grass
	p.Parent = folder
	return p
end
plate(Color3.fromRGB(92, 116, 62), 0, 0, 60, 40)

local STYLES = {
	spark = { tex = "sparkles_main.dds", glow = 1, size = { 0, 1, 0.55, 0.65, 1, 0.1 }, fade = { 0, 1, 0.65, 1, 1, 0 }, par = true, squash = 1.6, drag = 4 },
	flash = { tex = "explosion01_implosion_main.dds", glow = 1, size = { 0, 0.45, 0.18, 1, 1, 0.7 }, fade = { 0, 1, 0.3, 0.85, 1, 0 } },
	mote = { tex = "explosion01_implosion_main.dds", glow = 1, size = { 0, 0.4, 0.2, 1, 1, 0.1 }, fade = { 0, 0.6, 0.15, 1, 0.7, 0.8, 1, 0 }, drag = 1.5 },
	fire = { tex = "explosion01_core_main.dds", glow = 1, size = { 0, 0.4, 0.35, 1, 1, 0.55 }, fade = { 0, 1, 0.45, 0.8, 1, 0 }, drag = 3, turn = 80 },
	dust = { tex = "smoke_main.dds", glow = 0, lit = 0.55, size = { 0, 0.35, 0.3, 0.75, 1, 1 }, fade = { 0, 0, 0.12, 1, 0.55, 0.6, 1, 0 }, drag = 4, turn = 35 },
	ring = { tex = "explosion01_shockwave_main.dds", glow = 0.8, size = { 0, 0.15, 0.25, 0.62, 0.6, 0.9, 1, 1 }, fade = { 0, 1, 0.45, 0.75, 1, 0 }, flat = true },
	glint = { tex = "sparkles_main.dds", glow = 1, size = { 0, 0.1, 0.25, 1, 0.55, 0.45, 0.75, 0.75, 1, 0 }, fade = { 0, 1, 0.8, 1, 1, 0 }, drag = 3, turn = 60 },
}

local function seq(list, scale, invert)
	local k = {}
	for i = 1, #list, 2 do
		k[#k + 1] = NumberSequenceKeypoint.new(list[i], invert and (1 - list[i + 1]) or list[i + 1] * scale)
	end
	return NumberSequence.new(k)
end

-- curve = "old" (2 couleurs) ou "new" (3 couleurs : départ vif, milieu, fin refroidie / vieillie)
local function colors(style, a, b, curve)
	if curve == "old" then
		return ColorSequence.new(a, b)
	end
	local first, last
	if style.glow > 0 then
		first, last = a, b:Lerp(Color3.new(0, 0, 0), 0.3)
	else
		first, last = a:Lerp(Color3.new(1, 1, 1), 0.15), b:Lerp(Color3.new(0, 0, 0), 0.25)
	end
	return ColorSequence.new({ ColorSequenceKeypoint.new(0, first), ColorSequenceKeypoint.new(0.4, first:Lerp(b, 0.7)), ColorSequenceKeypoint.new(1, last) })
end

local function host(pos)
	local p = Instance.new("Part")
	p.Anchored, p.CanCollide, p.Transparency, p.Size = true, false, 1, Vector3.one * 0.05
	p.Position = pos
	p.Parent = folder
	return p
end

-- Une émission : count particules, `life` s, taille max `size` studs.
local function burst(kind, pos, a, b, curve, count, size, life, speed, spread, gravity)
	local st = STYLES[kind]
	local part = host(pos)
	local e = Instance.new("ParticleEmitter")
	e.Texture = PATH .. st.tex
	e.LightEmission, e.LightInfluence = st.glow, st.lit or 0
	e.Brightness = st.glow > 0 and 2 or 1
	e.Size, e.Transparency = seq(st.size, size), seq(st.fade, 1, true)
	e.Color = colors(st, a, b, curve)
	e.Lifetime = NumberRange.new(life * 0.75, life)
	e.Speed = NumberRange.new(speed * 0.6, speed)
	e.SpreadAngle = Vector2.new(spread, spread)
	e.Acceleration = Vector3.new(0, -(gravity or 0), 0)
	e.Drag = st.drag or 0
	e.Rate, e.Enabled = 0, false
	e.RotSpeed = NumberRange.new(-(st.turn or 0), st.turn or 0)
	if not st.par then
		e.Rotation = NumberRange.new(0, 360)
	end
	if st.par then
		e.Orientation = Enum.ParticleOrientation.VelocityParallel
		e.Squash = NumberSequence.new(st.squash)
	end
	if st.flat then
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.Speed = NumberRange.new(0.02, 0.02)
	end
	e.Parent = part
	e:Emit(count)
	task.delay(life + 1, function() part:Destroy() end)
end

local SCENES = {
	-- Dague M1 : traits courts menthe + accent violet, flash blanc-menthe.
	dagues = function(x, curve)
		local p = Vector3.new(x, TOP + 3, 0)
		local main, accent = Color3.fromRGB(150, 235, 200), Color3.fromRGB(110, 60, 140)
		local glow = main:Lerp(Color3.new(1, 1, 1), 0.6)
		burst("flash", p, glow, main, curve, 1, 5, 0.18, 0, 0, 0)
		burst("spark", p, glow, main, curve, 22, 1.2, 0.35, 40, 70, 25)
		burst("spark", p, accent:Lerp(main, 0.3), accent, curve, 10, 0.9, 0.3, 28, 90, 25)
		burst("glint", p, glow, main, curve, 8, 1.6, 0.5, 14, 180, 0)
	end,
	-- Masse M1 : onde de choc sable + poussière + éclats de sol.
	masses = function(x, curve)
		local p = Vector3.new(x, TOP + 0.3, 0)
		local main, accent = Color3.fromRGB(235, 205, 165), Color3.fromRGB(160, 160, 170)
		local glow = main:Lerp(Color3.new(1, 1, 1), 0.6)
		burst("ring", p, glow, main, curve, 1, 16, 0.5, 0, 0, 0)
		burst("flash", p + Vector3.new(0, 2, 0), glow, main, curve, 1, 6, 0.2, 0, 0, 0)
		burst("dust", p, main:Lerp(Color3.new(1, 1, 1), 0.3), main, curve, 12, 5, 0.9, 9, 90, -1)
		burst("spark", p, glow, accent, curve, 16, 1, 0.5, 34, 60, 40)
	end,
	-- Bâton de feu : éruption de braises orange.
	feu = function(x, curve)
		local p = Vector3.new(x, TOP + 1, 0)
		local main, accent = Color3.fromRGB(255, 125, 45), Color3.fromRGB(255, 110, 30)
		local glow = main:Lerp(Color3.new(1, 1, 1), 0.6)
		burst("flash", p + Vector3.new(0, 2, 0), glow, main, curve, 1, 7, 0.22, 0, 0, 0)
		burst("fire", p, glow, accent, curve, 7, 4.5, 0.6, 9, 60, -6)
		burst("mote", p, glow, main, curve, 18, 1.2, 0.8, 16, 80, -4)
		burst("spark", p, glow, accent, curve, 20, 1, 0.5, 32, 60, -3)
	end,
	-- Bâton damné : ombre violette, fumée persistante.
	damnes = function(x, curve)
		local p = Vector3.new(x, TOP + 1.5, 0)
		local main, accent = Color3.fromRGB(165, 65, 225), Color3.fromRGB(90, 30, 110)
		local glow = main:Lerp(Color3.new(1, 1, 1), 0.6)
		burst("flash", p, glow, main, curve, 1, 6, 0.2, 0, 0, 0)
		burst("dust", p, main, accent, curve, 14, 4.5, 1.0, 7, 120, -1)
		burst("mote", p, glow, main, curve, 16, 1.2, 0.8, 14, 90, -3)
		burst("glint", p, glow, accent, curve, 10, 1.5, 0.6, 16, 180, 0)
	end,
}

local scene = SCENES[EFFECT]
-- Réémission en boucle (tous les 0,25 s, 24 fois) pour qu'une capture tombe en plein effet.
task.spawn(function()
	for _ = 1, 40 do
		if not folder.Parent then
			return
		end
		scene(-12, "old")
		scene(12, "new")
		task.wait(0.25)
	end
end)
return "ok " .. EFFECT
