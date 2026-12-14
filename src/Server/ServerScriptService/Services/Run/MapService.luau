local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local MapLight = require(ReplicatedStorage.Shared.MapLight)

-- Builds the map of the run (Config.Maps[Config.Run.Map]) in Workspace.Map when the server starts, before any
-- player can arrive (the module of Shared that the map names as its Builder). Players and enemies are held inside by their own limit.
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

	-- Characters still appear at the place's spawn plate, but in a run it is not seen or stood on.
	local plate = workspace:FindFirstChildWhichIsA("SpawnLocation")
	if plate then
		plate.Transparency, plate.CanCollide = 1, false
		local decal = plate:FindFirstChildOfClass("Decal")
		if decal then
			decal:Destroy()
		end
	end

	local map = Config.Maps[Config.Run.Map]
	local builder = require(ReplicatedStorage.Shared[map.Builder])
	local folder, count = builder.build(map, workspace)
	MapLight.apply(map.Lighting)
	print(`[MapService] map {map.Name} built props={count} parts={#folder:GetDescendants()}`)
end

return MapService
