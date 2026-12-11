local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Arena = require(ReplicatedStorage.Shared.Arena)
local Config = require(ReplicatedStorage.Shared.Config)
local MapLight = require(ReplicatedStorage.Shared.MapLight)

local OUTSIDE_SIZE = 2048 -- the size of the grey plate this replaces, so no void shows past the tree band

-- Builds the map of the run (Config.Maps[Config.Run.Map]) in Workspace.Map when the server starts, before any
-- player can arrive. Trees block nothing: players and enemies are held inside by their own limit.
local MapService = Owl.CreateService({
	Name = "MapService",
})

-- An anchored box that nothing can touch, hit or collide with. The floors are made solid after it (MISTAKE.md 24).
local function block(
	parent: Instance,
	name: string,
	size: Vector3,
	position: Vector3,
	color: Color3,
	material: Enum.Material
)
	local part = Instance.new("Part")
	part.Name = name
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Size = size
	part.Position = position
	part.Color = color
	part.Material = material
	part.TopSurface = Enum.SurfaceType.Studs
	part.Parent = parent
	return part
end

-- A trunk and two crowns, stacked: the whole tree is `scale` times the size written here.
local function makeTree(parent: Instance, x: number, z: number, scale: number, cfg)
	local trunkHeight = 4 * scale
	local model = Instance.new("Model")
	model.Name = "Tree"
	block(
		model,
		"Trunk",
		Vector3.new(1.6, 4, 1.6) * scale,
		Vector3.new(x, trunkHeight / 2, z),
		cfg.Trunk,
		Enum.Material.Plastic
	)
	block(
		model,
		"CrownLow",
		Vector3.new(7, 3, 7) * scale,
		Vector3.new(x, trunkHeight + 1.5 * scale, z),
		cfg.Leaves[1],
		Enum.Material.Plastic
	)
	block(
		model,
		"CrownHigh",
		Vector3.new(4.5, 3, 4.5) * scale,
		Vector3.new(x, trunkHeight + 4.5 * scale, z),
		cfg.Leaves[2],
		Enum.Material.Plastic
	)
	model.Parent = parent
end

function MapService:OwlInit()
	-- The lobby's plate, and Studio's default Baseplate (MISTAKE.md 12), would show through or fight the floor.
	for _, name in { "Ground", "Baseplate" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local map = Config.Maps[Config.Run.Map]
	local folder = Instance.new("Folder")
	folder.Name = "Map"

	local depth = map.Trees.BandDepth
	block(
		folder,
		"Outside",
		Vector3.new(OUTSIDE_SIZE, 1, OUTSIDE_SIZE),
		Vector3.new(0, -0.6, 0), -- its top is 0.1 below the floor's, so the two never fight
		map.Outside,
		map.Floor.Material
	)
	block(
		folder,
		"Floor",
		Vector3.new(2 * (map.HalfX + depth), 1, 2 * (map.HalfZ + depth)),
		Vector3.new(0, -0.5, 0),
		map.Floor.Color,
		map.Floor.Material
	)

	for _, name in { "Outside", "Floor" } do
		local floor = folder[name] :: BasePart
		floor.CanCollide, floor.CanQuery = true, true -- the character stands on them
	end

	local trees = Instance.new("Folder")
	trees.Name = "Trees"
	local list = Arena.treePositions(map)
	for _, tree in list do
		makeTree(trees, tree.x, tree.z, tree.scale, map.Trees)
	end
	trees.Parent = folder
	folder.Parent = workspace
	MapLight.apply(map.Lighting)
	print(`[MapService] map built trees={#list} parts={#list * 3 + 2}`)
end

return MapService
