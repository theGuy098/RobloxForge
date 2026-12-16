--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SessionRegistry = Loader.load("logic", "SessionRegistry")

return function()
	it("bloque la double connexion sur un même serveur", function()
		local registry = SessionRegistry.new()
		expect(registry:begin(1)).to.equal(true)
		expect(registry:begin(1)).to.equal(false)
		expect(registry:activate(1)).to.equal(true)
		expect(registry:begin(1)).to.equal(false)
	end)

	it("autorise une nouvelle session après libération", function()
		local registry = SessionRegistry.new()
		registry:begin(1)
		registry:activate(1)
		expect(registry:release(1)).to.equal(true)
		expect(registry:begin(1)).to.equal(true)
	end)

	it("refuse d'activer ou de libérer une session inexistante", function()
		local registry = SessionRegistry.new()
		expect(registry:activate(9)).to.equal(false)
		expect(registry:release(9)).to.equal(false)
		registry:begin(9)
		registry:activate(9)
		expect(registry:activate(9)).to.equal(false)
	end)

	it("tient 1000 cycles de session sans fuite", function()
		local registry = SessionRegistry.new()
		for userId = 1, 1000 do
			expect(registry:begin(userId)).to.equal(true)
			registry:activate(userId)
		end
		expect(registry:count()).to.equal(1000)
		for userId = 1, 1000 do
			registry:release(userId)
		end
		expect(registry:count()).to.equal(0)
	end)
end
