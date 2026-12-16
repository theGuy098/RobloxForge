--!strict
-- Seau à jetons (token bucket) pour limiter la fréquence des requêtes.
-- Logique pure : l'horloge est fournie par l'appelant (secondes).

export type Limiter = {
	allow: (self: Limiter, key: any, now: number) -> boolean,
	forget: (self: Limiter, key: any) -> (),
}

type Bucket = { tokens: number, last: number }

local RateLimiter = {}

function RateLimiter.new(capacity: number, refillPerSecond: number): Limiter
	local buckets: { [any]: Bucket } = {}

	local limiter = {} :: Limiter

	function limiter.allow(_: Limiter, key: any, now: number): boolean
		local bucket = buckets[key]
		if bucket == nil then
			bucket = { tokens = capacity, last = now }
			buckets[key] = bucket
		end
		local elapsed = math.max(0, now - bucket.last)
		bucket.tokens = math.min(capacity, bucket.tokens + elapsed * refillPerSecond)
		bucket.last = now
		if bucket.tokens >= 1 then
			bucket.tokens -= 1
			return true
		end
		return false
	end

	function limiter.forget(_: Limiter, key: any)
		buckets[key] = nil
	end

	return limiter
end

return RateLimiter
