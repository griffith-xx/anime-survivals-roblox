local HttpService = game:GetService("HttpService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TeleportService = game:GetService("TeleportService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local LobbyNpcs = require(ReplicatedStorage.Shared.LobbyNpcs)
local LobbyVoxel = require(ReplicatedStorage.Shared.LobbyVoxel)
local MapLight = require(ReplicatedStorage.Shared.MapLight)
local MapUnlock = require(ReplicatedStorage.Shared.MapUnlock)
local ModelBuild = require(ReplicatedStorage.Shared.ModelBuild)
local PartyPads = require(ReplicatedStorage.Shared.PartyPads)

local RateLimiter = Owl.Util.RateLimiter

-- Module level: player hooks run before OwlInit (MISTAKE.md 3).
local sentHost: { [Player]: boolean } = {} -- last IsHost sent to each player
local soloUntil: { [number]: number } = {} -- UserId -> os.clock() deadline of a solo teleport that is under way

-- Options for a new reserved run server. The run server reads `map` from the teleport data (Main.server); `mode` is read
-- by Studio only.
local function runOptions(mapId: string): TeleportOptions
	local options = Instance.new("TeleportOptions")
	options.ReservedServerId = HttpService:GenerateGUID(false) -- never sent to a client
	options:SetTeleportData({ mode = "Run", map = mapId })
	return options
end

-- Party pads: the server reads who stands on each one, and the first on a pad is its host
-- (GAME_DESIGN.md, Party and flow). The host's Start takes the pad's party to a run server of its own.
local LobbyService = Owl.CreateService({
	Name = "LobbyService",
	Dependencies = { "PlayerDataService" },
	Middleware = {
		-- No type check: a service-wide one also rejects a Property read (MISTAKE.md 9). Play and Start check their
		-- map argument with MapUnlock.resolve.
		Inbound = { RateLimiter.perPlayer(2, 1, "LobbyService") },
	},
	Client = {
		IsHost = Owl.CreateProperty(false),
		Notice = Owl.CreateSignal(), -- (text) to the party of a pad whose teleport failed
	},
})

-- Words in the lobby: each stall's sign and a name floating over its roof, the pads' hint and the boards.
local TEXT = Color3.fromRGB(255, 214, 120)

local function textLabel(parent: Instance, value: string, color: Color3)
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Text = value
	text.Font = Enum.Font.GothamBlack
	text.TextScaled = true
	text.TextColor3 = color
	text.TextStrokeTransparency = 0
	text.Parent = parent
end

-- A floating name, sized in studs so it shrinks with distance (an offset size stays the same on screen).
local function floating(adornee: BasePart, value: string, width: number, height: number, up: number, color: Color3)
	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(width, height)
	board.StudsOffsetWorldSpace = Vector3.new(0, up, 0)
	board.MaxDistance = 320
	board.Parent = adornee
	textLabel(board, value, color)
end

local function dressSigns(map: Folder)
	for id, stall in LobbyVoxel.Config.Stalls do
		local sign = map.Props[`Sign_{id}`]
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back -- the sign's front, local +Z
		gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
		gui.PixelsPerStud = 50
		gui.Parent = sign
		textLabel(gui, string.upper(stall.Title), TEXT)
		floating(sign, stall.Title, 24, 5, 14, TEXT) -- so the stall reads from across the square
	end
	floating(map.Props.PortalLintel, "PLAY", 24, 8, 12, Color3.fromRGB(120, 235, 255))
	floating(map.Props.PortalLintel, "Stand on a pad", 26, 3, 6, Color3.new(1, 1, 1))
	for _, part in map.Props:GetChildren() do
		if part.Name == "BoardPanel" then
			floating(part, "Leaderboard (soon)", 20, 3, 10, TEXT)
		end
	end
end

-- The chest shop (owner, 2026-12-18): a Common and an Epic chest, built from their data, stand on its counter facing the
-- street. They are looks only: anchored and walk-through.
local CHESTS = { { "TreasureChestCommonData", -6 }, { "TreasureChestEpicData", 6 } } -- data module, x along the counter
local CHEST_SCALE = 0.75 -- the data is 6.5 studs wide
local function dressShop(map: Folder)
	local assets = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Chests")
	local yaw = math.rad(LobbyVoxel.Config.Stalls.Shop.Yaw)
	local folder = Instance.new("Folder")
	folder.Name = "ShopChests"
	folder.Parent = map
	for _, entry in CHESTS do
		local x, z = LobbyVoxel.stallPoint("Shop", entry[2], LobbyVoxel.CounterAt)
		-- The chest's front (its lock) is local -Z; turn it to face the stall's front, which looks along yaw.
		local model =
			ModelBuild(require(assets:WaitForChild(entry[1])), CFrame.Angles(0, yaw - math.pi, 0), "ShopChest")
		model:ScaleTo(CHEST_SCALE)
		local box, size = model:GetBoundingBox()
		model:PivotTo(
			model:GetPivot() + Vector3.new(x - box.X, LobbyVoxel.CounterTop - (box.Y - size.Y / 2), z - box.Z)
		)
		for _, part in model:GetDescendants() do
			if part:IsA("BasePart") then
				part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			end
		end
		model.Parent = folder
	end
end

function LobbyService:OwlInit()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	MapLight.apply(Config.Lobby.Lighting)
	local map = LobbyVoxel.build(Config.Lobby.Pads, Config.Lobby.PadHalf, workspace) -- before any player can arrive
	dressSigns(map)
	dressShop(map)
	LobbyNpcs(map)
	-- One per Config.Lobby.Pads: { members = { UserId }, label = TextLabel, lockedUntil = number? }.
	-- lockedUntil is set while the pad's party is being teleported.
	self._pads = {}
end

-- The map a run starts on: the one a client sent, when it is a map that exists and that player has unlocked
-- (the host, for a pad), else Config.Run.Map.
function LobbyService:_resolveMap(plr: Player, mapId: any): string
	return MapUnlock.resolve(self.PlayerDataService:UnlockedSet(plr), mapId, Config.Maps, Config.Run.Map)
end

local function buildPad(at: Vector3): TextLabel
	local pad = Instance.new("Part")
	pad.Name = "PartyPad"
	pad.Size = Vector3.new(Config.Lobby.PadHalf * 2, 0.4, Config.Lobby.PadHalf * 2)
	pad.Position = at + Vector3.new(0, 0.2, 0)
	pad.Color = Config.Lobby.PadColor
	pad.Anchored = true
	pad.CanCollide = false
	pad.CanTouch = false
	pad.Parent = workspace

	local board = Instance.new("BillboardGui")
	board.Size = UDim2.fromScale(8, 2.7) -- studs, so it shrinks with distance
	board.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	board.MaxDistance = 90 -- and is gone across the square; walls hide it (not AlwaysOnTop)
	board.Parent = pad

	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundTransparency = 1
	label.TextColor3 = Color3.new(1, 1, 1)
	label.TextStrokeTransparency = 0
	label.TextScaled = true
	label.Text = `0/{Config.Lobby.Capacity}`
	label.Parent = board
	return label
end

-- The members of a pad who are still in this server.
local function playersOf(members: { number }): { Player }
	local found = {}
	for _, id in members do
		local plr = Players:GetPlayerByUserId(id)
		if plr then
			table.insert(found, plr)
		end
	end
	return found
end

-- A teleport that did not happen: the pad is usable again, and the next tick drops whoever stepped off.
function LobbyService:_release(pad, reason: string)
	pad.lockedUntil = nil
	warn("[LobbyService] teleport failed:", reason)
	self.Client.Notice:FireFor(playersOf(pad.members), "Teleport failed. Try again.")
end

-- Sends the pad's party to a new reserved server in one call. The pad stays locked until they are gone or
-- the teleport fails.
function LobbyService:_teleport(pad, mapId: string)
	local lockedUntil = os.clock() + Config.Lobby.StartTimeout
	pad.lockedUntil = lockedUntil
	pad.label.Text = "Starting..."
	local options = runOptions(mapId)
	local party = playersOf(pad.members)
	task.spawn(function()
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, party, options)
		end)
		-- A late failure must not unlock a newer attempt.
		if not ok and pad.lockedUntil == lockedUntil then
			self:_release(pad, err)
		end
	end)
end

-- A solo teleport that did not happen: the player can press Play again.
function LobbyService:_releaseSolo(plr: Player, reason: string)
	soloUntil[plr.UserId] = nil
	warn("[LobbyService] solo teleport failed:", reason)
	self.Client.Notice:FireFor({ plr }, "Teleport failed. Try again.")
end

-- Sends one player to a run server of their own, whether or not they stand on a pad.
function LobbyService:_teleportSolo(plr: Player, mapId: string)
	local deadline = os.clock() + Config.Lobby.StartTimeout
	soloUntil[plr.UserId] = deadline
	local options = runOptions(mapId)
	task.spawn(function()
		local ok, err = pcall(function()
			TeleportService:TeleportAsync(game.PlaceId, { plr }, options)
		end)
		-- A late failure must not unlock a newer attempt.
		if not ok and soloUntil[plr.UserId] == deadline then
			self:_releaseSolo(plr, err)
		end
	end)
end

function LobbyService:OwlStart()
	for i, at in Config.Lobby.Pads do
		self._pads[i] = { members = {}, label = buildPad(at) }
	end
	TeleportService.TeleportInitFailed:Connect(function(plr, result, message)
		if soloUntil[plr.UserId] then
			self:_releaseSolo(plr, `{result.Name} {message}`)
		end
		for _, pad in self._pads do
			if pad.lockedUntil and table.find(pad.members, plr.UserId) then
				self:_release(pad, `{result.Name} {message}`)
			end
		end
	end)
	Owl.Util.Scheduler:Every(Config.Lobby.TickSeconds, function()
		self:_tick()
	end, { BudgetCost = 0.2 })
end

-- The root of a living character, or nil.
local function rootOf(plr: Player)
	local char = plr.Character
	local humanoid = char and char:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then
		return char:FindFirstChild("HumanoidRootPart")
	end
	return nil
end

function LobbyService:_tick()
	local players = Players:GetPlayers()
	local leaving = {} -- UserIds being teleported: they join no other pad meanwhile
	for id, deadline in soloUntil do
		if os.clock() >= deadline then
			soloUntil[id] = nil -- never left: Play works again
		else
			leaving[id] = true
		end
	end
	for _, pad in self._pads do
		if pad.lockedUntil then
			if #playersOf(pad.members) == 0 then
				pad.lockedUntil = nil -- everyone made it
			elseif os.clock() >= pad.lockedUntil then
				self:_release(pad, "timed out")
			else
				for _, id in pad.members do
					leaving[id] = true
				end
			end
		end
	end

	local hosts = {}
	for i, pad in self._pads do
		if pad.lockedUntil then
			continue -- keeps its members and has no host
		end
		local at = Config.Lobby.Pads[i]
		local standing = {}
		for _, plr in players do
			local root = rootOf(plr)
			if
				root
				and not leaving[plr.UserId]
				and PartyPads.inside(root.Position.X, root.Position.Z, at.X, at.Z, Config.Lobby.PadHalf)
			then
				table.insert(standing, plr.UserId)
			end
		end
		-- A player who left the game or died is not listed, so they drop out here.
		pad.members = PartyPads.step(pad.members, standing, Config.Lobby.Capacity)
		pad.label.Text = `{#pad.members}/{Config.Lobby.Capacity}`
		if pad.members[1] then
			hosts[pad.members[1]] = true
		end
	end
	for _, plr in players do
		local isHost = hosts[plr.UserId] == true
		if sentHost[plr] ~= isHost then
			sentHost[plr] = isHost
			self.Client.IsHost:SetFor(plr, isHost)
		end
	end
end

function LobbyService:OwlOnPlayerRemoving(plr: Player)
	sentHost[plr] = nil
	soloUntil[plr.UserId] = nil
end

-- Intent only. True when the caller is now being sent to a run of their own. False when they are already leaving,
-- or their pad's party is being sent. `mapId` is the map picked in the Maps window; anything that is not a map falls back
-- to Config.Run.Map, and so does a map the player has not unlocked.
function LobbyService.Client:Play(plr: Player, mapId: any): boolean
	if soloUntil[plr.UserId] then
		return false
	end
	for _, pad in self._pads do
		if pad.lockedUntil and table.find(pad.members, plr.UserId) then
			return false
		end
	end
	local picked = self:_resolveMap(plr, mapId)
	print(`[LobbyService] play solo user={plr.UserId} map={picked}`)
	self:_teleportSolo(plr, picked)
	return true
end

-- Intent only. True when the caller hosts a pad that is not already starting. The host's map is the party's (GAME_DESIGN.md).
function LobbyService.Client:Start(plr: Player, mapId: any): boolean
	if soloUntil[plr.UserId] then
		return false -- already on the way to a solo run (Play)
	end
	for i, pad in self._pads do
		if pad.members[1] == plr.UserId and not pad.lockedUntil then
			local picked = self:_resolveMap(plr, mapId)
			print(`[LobbyService] start pad={i} members={table.concat(pad.members, ",")} map={picked}`)
			self:_teleport(pad, picked)
			return true
		end
	end
	return false
end

return LobbyService
