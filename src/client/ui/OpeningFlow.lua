--!strict
-- Déroule un geste d'ouverture (plan §20.4) pour n'importe quel écran : le corps du personnage bouge, puis
-- l'écran prend la place de l'objet. Le minutage vient de logic/GesturePlan, la découpe de PageReveal, le
-- corps et l'objet du `presenter` (UiGestureController). Le geste ne bloque rien : tout toucher ou clic qui
-- commence pendant l'ouverture l'achève d'un coup.
--
-- Un écran neuf : `local reveal = PageReveal.wrap(voile, "Nom")`, la fenêtre dans `reveal.holder`, puis
-- `OpeningFlow.start("identifiant", { backdrop = voile, reveal = reveal, rest = 0.45 })` à l'ouverture et
-- `OpeningFlow.finish()` à la fermeture. Le geste se choisit dans GesturePlan.

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local GesturePlan = require(ReplicatedStorage:WaitForChild("Shared").logic.GesturePlan)
local PageReveal = require(script.Parent.PageReveal)

local OpeningFlow = {}

-- Corps du personnage et objet tenu. Absent (tests, menu d'accueil) : l'écran s'ouvre sans geste.
export type Presenter = {
	inCombat: () -> boolean,
	begin: (gesture: GesturePlan.Gesture) -> (),
	-- Centre de l'objet à l'écran (repère de l'interface), ou nil s'il n'est pas visible.
	origin: () -> Vector2?,
	finish: () -> (),
}
OpeningFlow.presenter = nil :: Presenter?

-- Réglage « réduire les mouvements » du jeu ; celui de Roblox s'ajoute.
OpeningFlow.animationsEnabled = true

local history: GesturePlan.History = {}

function OpeningFlow.animationsActive(): boolean
	return OpeningFlow.animationsEnabled and not GuiService.ReducedMotionEnabled
end

-- Choisit la version (longue, courte, immédiate) et lance le geste du corps s'il y a lieu.
function OpeningFlow.plan(id: string, switching: boolean): GesturePlan.Plan
	local presenter = OpeningFlow.presenter
	local plan = GesturePlan.open(history, id, {
		now = os.clock(),
		inCombat = presenter ~= nil and presenter.inCombat(),
		reducedMotion = not OpeningFlow.animationsActive(),
		-- Sans corps à animer, il n'y a rien à attendre avant l'écran.
		switching = switching or presenter == nil,
	})
	if plan.body and presenter ~= nil then
		presenter.begin(plan.gesture)
	end
	return plan
end

export type Options = {
	backdrop: GuiObject,
	reveal: PageReveal.Host,
	-- Transparence du voile une fois l'écran ouvert.
	rest: number,
	switching: boolean?,
}

-- Lance l'ouverture ; renvoie la fonction qui l'arrête net (sans la terminer).
function OpeningFlow.start(id: string, options: Options): () -> ()
	local plan = OpeningFlow.plan(id, options.switching == true)
	local presenter = OpeningFlow.presenter
	-- Mouvements réduits : l'écran paraît à sa place, seul le voile se fond.
	local kind = if OpeningFlow.animationsActive() then plan.gesture.reveal else "none"
	local connections: { RBXScriptConnection } = {}
	local origin: Vector2? = nil
	local function step(elapsed: number)
		local shown = elapsed >= plan.revealAt
		if shown and origin == nil and presenter ~= nil and plan.body then
			origin = presenter.origin()
		end
		options.backdrop.Visible = shown
		options.reveal.clip.Visible = shown
		if shown then
			local a = GesturePlan.reveal(plan, elapsed)
			options.backdrop.BackgroundTransparency = 1 - (1 - options.rest) * a
			options.reveal.set(a, kind, origin)
		end
	end
	local function stop()
		for _, connection in connections do
			connection:Disconnect()
		end
		table.clear(connections)
	end
	step(0)
	if plan.total <= 0 then
		return stop
	end
	local started = os.clock()
	local function finish()
		stop()
		step(GesturePlan.skip(plan))
	end
	table.insert(
		connections,
		RunService.RenderStepped:Connect(function()
			local elapsed = os.clock() - started
			if elapsed >= plan.total then
				finish()
			else
				step(elapsed)
			end
		end)
	)
	table.insert(
		connections,
		UserInputService.InputBegan:Connect(function(input: InputObject)
			local kindOfInput = input.UserInputType
			if
				kindOfInput == Enum.UserInputType.Touch
				or kindOfInput == Enum.UserInputType.MouseButton1
			then
				finish()
			end
		end)
	)
	return stop
end

-- L'écran se ferme : le personnage range l'objet.
function OpeningFlow.finish()
	local presenter = OpeningFlow.presenter
	if presenter ~= nil then
		presenter.finish()
	end
end

return OpeningFlow
