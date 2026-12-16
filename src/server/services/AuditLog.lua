--!strict
-- Journal d'audit : tampon circulaire en mémoire + sortie console.
-- Contient les rejets de remotes, les échecs de session et les migrations.
-- La persistance durable (transactions, loot rare) est ajoutée en phase 8.

local HttpService = game:GetService("HttpService")

export type Level = "info" | "warn"

export type Entry = {
	t: number,
	serverId: string,
	kind: string,
	level: Level,
	payload: { [string]: any },
}

local AuditLog = {}

local buffer: { Entry } = {}
local capacity = 500

function AuditLog.configure(bufferSize: number)
	capacity = bufferSize
end

function AuditLog.record(kind: string, payload: { [string]: any }?, level: Level?)
	local entry: Entry = {
		t = os.time(),
		serverId = game.JobId,
		kind = kind,
		level = level or "info",
		payload = payload or {},
	}
	table.insert(buffer, entry)
	while #buffer > capacity do
		table.remove(buffer, 1)
	end

	local ok, encoded = pcall(HttpService.JSONEncode, HttpService, entry.payload)
	local line =
		string.format("[audit] %s %s", kind, if ok then encoded else "<payload non sérialisable>")
	if entry.level == "warn" then
		warn(line)
	else
		print(line)
	end
end

function AuditLog.recent(count: number): { Entry }
	local result: { Entry } = {}
	for i = math.max(1, #buffer - count + 1), #buffer do
		table.insert(result, buffer[i])
	end
	return result
end

function AuditLog.count(kind: string): number
	local n = 0
	for _, entry in buffer do
		if entry.kind == kind then
			n += 1
		end
	end
	return n
end

return AuditLog
