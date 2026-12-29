--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bipede = Loader.load("logic", "monstres/poses/Bipede")
local Poses = Loader.load("logic", "monstres/Poses")

local STYLES = {
	"griffes",
	"morsure",
	"ecrasement",
	"coup_poing",
	"coup_queue",
	"corne",
	"piqure",
	"bec",
	"lame",
	"pince",
	"tentacule",
	"crachat",
	"inconnu",
}
local VARIANTES =
	{ "souffle", "jet", "cri", "onde", "attrape", "rayon", "ruee", "bond", "roulade", "plongeon" }
local ANIMS = {
	"repos",
	"marche",
	"course",
	"reaction",
	"etourdi",
	"mort",
	"m1",
	"charge_prepare",
	"charge",
	"charge_fin",
	"cone_prepare",
	"cone_frappe",
}
local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local MORPHOTYPES = { "Bipede", "BipedeBestial", "Massif" }

local function fini(v: number): boolean
	return v == v and math.abs(v) < 20
end

local function verifierPose(pose, etiquette: string, erreurs: { string })
	for nom, tr in pose do
		for _, champ in CHAMPS do
			local v = tr[champ]
			if v ~= nil and not fini(v) then
				table.insert(
					erreurs,
					string.format("%s %s.%s = %s", etiquette, nom, champ, tostring(v))
				)
			end
		end
	end
end

return function()
	describe("Bipede : poses des membres", function()
		it(
			"aucun NaN ni valeur énorme, pour toutes les animations, styles et variantes",
			function()
				local erreurs = {}
				for _, anim in ANIMS do
					for _, amp in { 0.3, 1, 2 } do
						local base = { amplitude = amp, posture = 1, phase = 0.3 }
						for _, t in { 0, 0.1, 0.25, 0.5, 0.8, 1.5 } do
							verifierPose((Bipede.sample(anim, t, base)), anim, erreurs)
							for _, s in STYLES do
								base.style = s
								verifierPose(
									(Bipede.sample(anim, t, base)),
									anim .. "/" .. s,
									erreurs
								)
							end
							base.style = nil
							for _, v in VARIANTES do
								base.variante = v
								verifierPose(
									(Bipede.sample(anim, t, base)),
									anim .. "/" .. v,
									erreurs
								)
							end
						end
					end
				end
				if #erreurs > 0 then
					error(
						#erreurs
							.. " problèmes :\n  "
							.. table.concat(erreurs, "\n  ", 1, math.min(#erreurs, 10)),
						0
					)
				end
			end
		)

		it("marche : les jambes sont en opposition et les bras opposés aux jambes", function()
			local pose = Bipede.sample("marche", 0.25, { amplitude = 1, posture = 1, phase = 0 })
			assert(
				math.abs(pose.HancheG.rx + pose.HancheD.rx) < 1e-9
					and math.abs(pose.HancheG.rx) > 0.2,
				"jambes"
			)
			assert(
				pose.EpauleG.rx * pose.HancheG.rx < 0,
				"bras opposé à la jambe du même côté"
			)
		end)

		it("course : plus ample que la marche", function()
			local p = { amplitude = 1, posture = 1, phase = 0 }
			local marche = Bipede.sample("marche", 0.25, p)
			local course = Bipede.sample("course", 0.25, p)
			assert(math.abs(course.HancheG.rx) > math.abs(marche.HancheG.rx), "course plus ample")
		end)

		it("style inconnu : même geste que le coup de poing", function()
			local a = Bipede.sample(
				"m1",
				0.2,
				{ amplitude = 1, posture = 1, phase = 0, duree = 0.5, style = "inconnu" }
			)
			local b = Bipede.sample(
				"m1",
				0.2,
				{ amplitude = 1, posture = 1, phase = 0, duree = 0.5, style = "coup_poing" }
			)
			assert(math.abs(a.EpauleD.rx - b.EpauleD.rx) < 1e-12, "style inconnu")
		end)

		it("Poses.pour : les trois morphotypes à deux jambes utilisent Bipede", function()
			for _, m in MORPHOTYPES do
				assert(Poses.pour(m) == Bipede, m)
			end
		end)
	end)
end
