local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local ForestArena = require(ReplicatedStorage.Shared.ForestArena)
local MapLight = require(ReplicatedStorage.Shared.MapLight)

-- Builds the map of the run (Config.Maps[Config.Run.Map]) in Workspace.Map when the server starts, before any
-- player can arrive (Shared/ForestArena). Players and enemies are held inside by their own limit.
local MapService = Owl.CreateService({
	Name = "MapService",
})

function MapService:OwlInit()
	-- The lobby's plate, and Studio's default Baseplate (MISTAKE.md 12), would show through or fight the floor.
	for _, name in { "Ground", "Baseplate" } do
		local old = workspace:FindFirstChild(name)
		if old then
			old:Destroy()
		end
	end

	local map = Config.Maps[Config.Run.Map]
	local folder, treeCount = ForestArena.build({
		HalfX = map.HalfX,
		HalfZ = map.HalfZ,
		Margin = map.Margin,
		BandDepth = map.Trees.BandDepth,
		Seed = map.Trees.Seed,
	}, workspace)
	MapLight.apply(map.Lighting)
	print(`[MapService] map built trees={treeCount} parts={#folder:GetDescendants()}`)
end

return MapService
