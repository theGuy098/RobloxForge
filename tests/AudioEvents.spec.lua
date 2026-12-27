--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Events = Loader.load("logic", "AudioEvents")
local Data = Loader.load("data", "AudioEventsData")
local SfxData = Loader.load("data", "SfxData")
local Assets = Loader.load("data", "AudioAssets")

return function()
	it("chaque événement a un fichier connu ou un repli ou le son natif", function()
		for name, event in Data.events do
			expect(event.files ~= nil or event.fallback ~= nil or event.native == true).to.equal(
				true
			)
			for _, file in event.files or {} do
				expect(Assets.files[file]).to.be.ok()
			end
			if event.fallback then
				expect(SfxData.sounds[event.fallback.sound]).to.be.ok()
			end
			expect(Events.resolve(name, 0.5).kind ~= "none").to.equal(true)
		end
	end)
	it("sans identifiant envoyé, on retombe sur le repli ; avec, sur le fichier", function()
		expect(Events.resolve("forge.marteau", 0).kind).to.equal("fallback")
		Assets.ids.bande_metier = "rbxassetid://1"
		expect(Events.resolve("forge.marteau", 0).kind).to.equal("file")
		Assets.ids.bande_metier = nil
	end)
	it("un nom inconnu ne plante pas", function()
		expect(Events.resolve("inconnu", 0).kind).to.equal("none")
	end)
	it("les noms couvrent pas, ui, récolte, forge, cuisine, monde", function()
		local seen = {}
		for _, name in Events.names() do
			seen[string.match(name, "^(%a+)%.")] = true
		end
		for _, family in { "pas", "ui", "recolte", "forge", "cuisine", "monde" } do
			expect(seen[family]).to.equal(true)
		end
	end)
end
