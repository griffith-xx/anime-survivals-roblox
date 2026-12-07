--!strict

-- Uniform grid over position arrays, rebuilt every tick, used to push overlapping enemies apart.

export type Grid = {
	cellSize: number,
	cells: { [number]: { number } },
	dx: { number },
	dz: { number },
	crowd: { number }, -- per enemy: how many others overlapped it in the last separate pass
}

local SpatialGrid = {}

function SpatialGrid.new(cellSize: number): Grid
	return { cellSize = cellSize, cells = {}, dx = {}, dz = {}, crowd = {} }
end

-- Key is unique while |cell z| < 32768.
local function key(cx: number, cz: number): number
	return cx * 65536 + cz
end

-- shortcut: fresh cell tables every call; reuse them if the tick time asks for it.
function SpatialGrid.rebuild(g: Grid, count: number, xs: { number }, zs: { number })
	local cells, size = {}, g.cellSize
	for i = 1, count do
		local k = key(math.floor(xs[i] / size), math.floor(zs[i] / size))
		local cell = cells[k]
		if cell == nil then
			cells[k] = { i }
		else
			cell[#cell + 1] = i
		end
	end
	g.cells = cells
end

-- Each enemy is pushed (radius - d) / 2 away from up to maxNeighbors others closer than radius.
-- Displacements come from the positions at the start of the pass and are applied afterwards, so the
-- result does not depend on enemy order. Stacked enemies split along a golden-angle direction.
-- A heavy kind is never pushed and never counts as crowded; others are still pushed away from it.
function SpatialGrid.separate(
	g: Grid,
	count: number,
	xs: { number },
	zs: { number },
	radius: number,
	maxNeighbors: number,
	kinds: { number }?,
	heavy: { [number]: boolean }?
)
	assert(radius <= g.cellSize, "SpatialGrid.separate: radius must fit in one cell")
	local cells, size, dxs, dzs, crowd = g.cells, g.cellSize, g.dx, g.dz, g.crowd
	for i = 1, count do
		local x, z = xs[i], zs[i]
		local cx, cz = math.floor(x / size), math.floor(z / size)
		local pushX, pushZ, seen = 0, 0, 0
		for ox = -1, 1 do
			for oz = -1, 1 do
				local cell = cells[key(cx + ox, cz + oz)]
				if cell then
					for n = 1, #cell do
						local j = cell[n]
						if j ~= i and seen < maxNeighbors then
							local ax, az = x - xs[j], z - zs[j]
							local d = math.sqrt(ax * ax + az * az)
							if d < radius then
								seen += 1
								local push = (radius - d) / 2
								if d == 0 then
									local angle = i * 2.399963
									pushX += math.cos(angle) * push
									pushZ += math.sin(angle) * push
								else
									pushX += ax / d * push
									pushZ += az / d * push
								end
							end
						end
					end
				end
			end
		end
		if kinds and heavy and heavy[kinds[i]] then
			pushX, pushZ, seen = 0, 0, 0
		end
		dxs[i], dzs[i] = pushX, pushZ
		crowd[i] = seen
	end
	for i = 1, count do
		xs[i] += dxs[i]
		zs[i] += dzs[i]
	end
end

return SpatialGrid
