--!strict

-- Client-side buffer of the two newest samples per enemy id. Callers pass every time
-- explicitly (server time for samples, os.clock() for staleness), so this stays pure.

type Rec = {
	slot: number,
	kind: number,
	hasPrev: boolean,
	prevT: number,
	prevX: number,
	prevZ: number,
	nextT: number,
	nextX: number,
	nextZ: number,
	seen: number,
}

export type Interp = {
	staleSeconds: number,
	count: number,
	ids: { number }, -- dense: active ids are ids[1..count]
	byId: { [number]: Rec },
}

local SnapshotInterpolator = {}

function SnapshotInterpolator.new(staleSeconds: number): Interp
	return { staleSeconds = staleSeconds, count = 0, ids = {}, byId = {} }
end

-- A serverTime not newer than the id's newest sample changes nothing.
function SnapshotInterpolator.set(
	i: Interp,
	id: number,
	kind: number,
	x: number,
	z: number,
	serverTime: number,
	now: number
)
	local r = i.byId[id]
	if r == nil then
		local slot = i.count + 1
		i.count = slot
		i.ids[slot] = id
		i.byId[id] = {
			slot = slot,
			kind = kind,
			hasPrev = false,
			prevT = serverTime,
			prevX = x,
			prevZ = z,
			nextT = serverTime,
			nextX = x,
			nextZ = z,
			seen = now,
		}
		return
	end
	if serverTime <= r.nextT then
		return
	end
	r.prevT, r.prevX, r.prevZ = r.nextT, r.nextX, r.nextZ
	r.hasPrev = true
	r.nextT, r.nextX, r.nextZ = serverTime, x, z
	r.kind = kind
	r.seen = now
end

function SnapshotInterpolator.sample(i: Interp, id: number, renderTime: number): (number, number)
	local r = i.byId[id]
	assert(r, "SnapshotInterpolator.sample: unknown id")
	if not r.hasPrev or renderTime >= r.nextT then
		return r.nextX, r.nextZ
	end
	if renderTime <= r.prevT then
		return r.prevX, r.prevZ
	end
	local a = (renderTime - r.prevT) / (r.nextT - r.prevT)
	return r.prevX + (r.nextX - r.prevX) * a, r.prevZ + (r.nextZ - r.prevZ) * a
end

-- Render clock: starts one interval behind the newest packet and advances in real time, so it
-- sits between the two newest samples. Held at the newest when the next packet is late.
function SnapshotInterpolator.renderTime(
	latestServerTime: number,
	latestArrival: number,
	now: number,
	interval: number
): number
	return math.min(latestServerTime, latestServerTime - interval + (now - latestArrival))
end

function SnapshotInterpolator.kindOf(i: Interp, id: number): number
	local r = i.byId[id]
	assert(r, "SnapshotInterpolator.kindOf: unknown id")
	return r.kind
end

-- Removes ids not accepted for more than staleSeconds, keeping ids dense (swap-remove).
function SnapshotInterpolator.sweep(i: Interp, now: number, onStale: (id: number) -> ())
	for slot = i.count, 1, -1 do
		local id = i.ids[slot]
		local r = i.byId[id]
		if now - r.seen > i.staleSeconds then
			local lastId = i.ids[i.count]
			i.ids[slot] = lastId
			i.byId[lastId].slot = slot
			i.ids[i.count] = nil :: any
			i.count -= 1
			i.byId[id] = nil
			onStale(id)
		end
	end
end

return SnapshotInterpolator
