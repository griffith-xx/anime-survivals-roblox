local Prism = require("../src/ReplicatedStorage/Shared/Prism")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

-- Rays point at the spots first, nearest first, as unit vectors.
do
	local rays = Prism.rays(0, 0, 1, 0, { 3, 0, 0, 4 }, 2, 0.5, 0.5)
	assert(#rays == 4, "two rays, two numbers each")
	assert(near(rays[1], 1) and near(rays[2], 0), "the first ray points at the first spot")
	assert(near(rays[3], 0) and near(rays[4], 1), "the second ray points at the second spot, as a unit vector")
end

-- A spot on the origin (the target itself) is skipped.
do
	local rays = Prism.rays(5, 5, 1, 0, { 5, 5, 5, 8 }, 1, 0.5, 0.5)
	assert(#rays == 2, "one ray")
	assert(near(rays[1], 0) and near(rays[2], 1), "the target's own spot is skipped, the ray goes to the next")
end

-- More spots than rays: only the nearest `count` are used.
do
	local rays = Prism.rays(0, 0, 1, 0, { 2, 0, 0, 2, -2, 0 }, 2, 0.5, 0.5)
	assert(#rays == 4, "count caps the rays")
	assert(near(rays[3], 0) and near(rays[4], 1), "the second ray is the second spot, the third spot is left")
end

-- Fewer spots than rays: the rest fan out round the beam's direction.
do
	local rays = Prism.rays(0, 0, 0, 1, {}, 3, 0.5, 0.5)
	assert(#rays == 6, "three rays with no spot at all")
	local up = math.pi / 2
	assert(near(rays[1], math.cos(up - 0.5)) and near(rays[2], math.sin(up - 0.5)), "first fan ray at -fan")
	assert(near(rays[3], 0) and near(rays[4], 1), "middle fan ray along the beam")
	assert(near(rays[5], math.cos(up + 0.5)) and near(rays[6], math.sin(up + 0.5)), "last fan ray at +fan")
end
do
	local rays = Prism.rays(0, 0, 1, 0, { 0, 3 }, 2, 0.5, 0.5)
	assert(near(rays[1], 0) and near(rays[2], 1), "one ray at the one spot")
	assert(near(rays[3], 1) and near(rays[4], 0), "the one left over goes along the beam")
end
do
	assert(#Prism.rays(0, 0, 1, 0, { 2, 0 }, 0, 0.5, 0.5) == 0, "no rays, nothing")
end

print("Prism ok")
