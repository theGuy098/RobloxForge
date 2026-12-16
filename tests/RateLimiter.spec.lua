--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RateLimiter = Loader.load("logic", "RateLimiter")

return function()
	it("autorise jusqu'à la capacité puis refuse", function()
		local limiter = RateLimiter.new(3, 1)
		expect(limiter:allow(1, 0)).to.equal(true)
		expect(limiter:allow(1, 0)).to.equal(true)
		expect(limiter:allow(1, 0)).to.equal(true)
		expect(limiter:allow(1, 0)).to.equal(false)
	end)

	it("recharge avec le temps", function()
		local limiter = RateLimiter.new(1, 2)
		expect(limiter:allow(1, 0)).to.equal(true)
		expect(limiter:allow(1, 0.1)).to.equal(false)
		expect(limiter:allow(1, 0.6)).to.equal(true)
	end)

	it("isole les joueurs entre eux", function()
		local limiter = RateLimiter.new(1, 0)
		expect(limiter:allow(1, 0)).to.equal(true)
		expect(limiter:allow(2, 0)).to.equal(true)
		expect(limiter:allow(1, 1)).to.equal(false)
	end)

	it("ne dépasse jamais la capacité après une longue pause", function()
		local limiter = RateLimiter.new(2, 10)
		limiter:allow(1, 0)
		expect(limiter:allow(1, 1000)).to.equal(true)
		expect(limiter:allow(1, 1000)).to.equal(true)
		expect(limiter:allow(1, 1000)).to.equal(false)
	end)
end
