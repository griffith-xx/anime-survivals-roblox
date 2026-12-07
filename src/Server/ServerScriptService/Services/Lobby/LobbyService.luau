local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local PartyPads = require(ReplicatedStorage.Shared.PartyPads)

local RateLimiter = Owl.Util.RateLimiter

-- Module level: player hooks run before OwlInit (MISTAKE.md 3).
local sentHost: { [Player]: boolean } = {} -- last IsHost sent to each player

-- Party pads: the server reads who stands on each one, and the first on a pad is its host
-- (GAME_DESIGN.md, Party and flow). Start only logs until the party can be teleported.
local LobbyService = Owl.CreateService({
	Name = "LobbyService",
	Middleware = {
		-- Start takes no arguments, so there is nothing to type check (MISTAKE.md 9).
		Inbound = { RateLimiter.perPlayer(2, 1, "LobbyService") },
	},
	Client = {
		IsHost = Owl.CreateProperty(false),
	},
})

function LobbyService:OwlInit()
	self._pads = {} -- { members = { UserId }, label = TextLabel }, one per Config.Lobby.Pads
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
	board.Size = UDim2.fromOffset(120, 40)
	board.StudsOffsetWorldSpace = Vector3.new(0, 8, 0)
	board.AlwaysOnTop = true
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

function LobbyService:OwlStart()
	for i, at in Config.Lobby.Pads do
		self._pads[i] = { members = {}, label = buildPad(at) }
	end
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
	local hosts = {}
	for i, pad in self._pads do
		local at = Config.Lobby.Pads[i]
		local standing = {}
		for _, plr in players do
			local root = rootOf(plr)
			if root and PartyPads.inside(root.Position.X, root.Position.Z, at.X, at.Z, Config.Lobby.PadHalf) then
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
end

-- Intent only. True when the caller hosts a pad.
function LobbyService.Client:Start(plr: Player): boolean
	for i, pad in self._pads do
		if pad.members[1] == plr.UserId then
			print(`[LobbyService] start pad={i} members={table.concat(pad.members, ",")}`)
			return true
		end
	end
	return false
end

return LobbyService
