--!strict
-- Accès client aux remotes du serveur. Le client n'envoie que des intentions ; le serveur valide tout.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteClient = {}

local REMOTES_TIMEOUT = 30
local MISSING_COOLDOWN = 5

local cache: { [string]: Instance } = {}
local missingUntil: { [string]: number } = {}

local function find(name: string): Instance?
	local cached: Instance? = cache[name]
	if cached ~= nil and cached.Parent ~= nil then
		return cached
	end
	local retryAt = missingUntil[name]
	if retryAt ~= nil and os.clock() < retryAt then
		return nil
	end
	local folder = ReplicatedStorage:WaitForChild("Remotes", REMOTES_TIMEOUT)
	local remote: Instance? = nil
	if folder ~= nil then
		remote = folder:WaitForChild(name, REMOTES_TIMEOUT)
	end
	if remote == nil then
		missingUntil[name] = os.clock() + MISSING_COOLDOWN
		return nil
	end
	cache[name] = remote
	missingUntil[name] = nil
	return remote
end

-- Appelle un RemoteFunction. Renvoie (true, résultat) ou (false, nil) si le serveur a rejeté la requête.
function RemoteClient.invoke(name: string, ...: any): (boolean, any)
	local remote = find(name)
	if remote == nil or not remote:IsA("RemoteFunction") then
		return false, nil
	end
	local args = table.pack(...)
	local ok, result = pcall(function()
		return remote:InvokeServer(table.unpack(args, 1, args.n))
	end)
	if not ok or result == nil then
		return false, nil
	end
	return true, result
end

function RemoteClient.fire(name: string, ...: any): boolean
	local remote = find(name)
	if remote == nil or not remote:IsA("RemoteEvent") then
		return false
	end
	remote:FireServer(...)
	return true
end

-- Écoute un événement envoyé par le serveur. Renvoie la connexion (ou nil si le remote est absent).
function RemoteClient.listen(name: string, callback: (payload: any) -> ()): RBXScriptConnection?
	local remote = find(name)
	if remote == nil or not remote:IsA("RemoteEvent") then
		return nil
	end
	return remote.OnClientEvent:Connect(callback)
end

return RemoteClient
