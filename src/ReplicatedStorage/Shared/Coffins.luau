--!strict

-- Downed players, oldest first, each with a revive countdown.

export type Coffin = { id: number, x: number, y: number, z: number, left: number }

local Coffins = {}

function Coffins.new(): { Coffin }
	return {}
end

local function indexOf(c: { Coffin }, id: number): number?
	for i, coffin in c do
		if coffin.id == id then
			return i
		end
	end
	return nil
end

function Coffins.get(c: { Coffin }, id: number): Coffin?
	local i = indexOf(c, id)
	return if i then c[i] else nil
end

-- A player who is already down keeps the first position and timer.
function Coffins.add(c: { Coffin }, id: number, x: number, y: number, z: number, seconds: number)
	if indexOf(c, id) == nil then
		table.insert(c, { id = id, x = x, y = y, z = z, left = seconds })
	end
end

function Coffins.remove(c: { Coffin }, id: number)
	local i = indexOf(c, id)
	if i then
		table.remove(c, i)
	end
end

-- Counts down; returns and removes those whose time is up, oldest first.
function Coffins.step(c: { Coffin }, dt: number): { Coffin }
	local due: { Coffin } = {}
	for _, coffin in c do
		coffin.left -= dt
		if coffin.left <= 0 then
			table.insert(due, coffin)
		end
	end
	for _, coffin in due do
		Coffins.remove(c, coffin.id)
	end
	return due
end

function Coffins.count(c: { Coffin }): number
	return #c
end

-- x, z pairs.
function Coffins.flat(c: { Coffin }): { number }
	local out = {}
	for _, coffin in c do
		table.insert(out, coffin.x)
		table.insert(out, coffin.z)
	end
	return out
end

return Coffins
