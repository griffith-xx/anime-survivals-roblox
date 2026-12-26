local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Placeholder look: the lobby screens are not designed yet (GAME_DESIGN.md). The buttons are stud-ui kit ones.
local LobbyController = Owl.CreateController({
	Name = "LobbyController",
})

function LobbyController:OwlInit()
	self.LobbyService = Owl.GetService("LobbyService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	self.MapController = Owl.GetController("MapController")
end

-- A chunky kit button: a dark lip under a rounder face (K.setKind recolours the lip), studs and a gloss band, the look
-- of the Settings tile.
local function chunky(parent: Instance, name: string, label: string, size: UDim2, kind: string, maxText: number)
	local button = K.button(parent, name, label, size, kind)
	button.Face.Label.UITextSizeConstraint.MaxTextSize = maxText -- the kit caps a button label at 40
	button.Face.Label.Size = UDim2.fromScale(0.86, 0.62)
	K.shine(button.Face, 3, 0.5)
	local face = button.Face
	local round = UDim.new(0.2, 0)
	face.Size = UDim2.new(1, 0, 1, -8)
	face.UICorner.CornerRadius = round
	face.Edge.UICorner.CornerRadius = round
	K.make("Frame", {
		Name = "Lip",
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = button.ZIndex,
		Parent = button,
	}, {
		K.make("UICorner", { CornerRadius = round }),
		K.make(
			"UIStroke",
			{ Thickness = 3, Color = Color3.fromRGB(22, 24, 32), ApplyStrokeMode = Enum.ApplyStrokeMode.Border }
		),
	})
	K.studs(face, 0.55)
	K.make("Frame", {
		Name = "Gloss",
		BackgroundColor3 = Color3.new(1, 1, 1),
		BackgroundTransparency = 0.8,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.05, 0.08),
		Size = UDim2.fromScale(0.9, 0.3),
		ZIndex = face.ZIndex + 1,
		Parent = face,
	}, { K.make("UICorner", { CornerRadius = round }) })
	K.setKind(button, kind)
	return button
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function LobbyController:OwlStart()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Lobby"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local notice = Instance.new("TextLabel")
	notice.Name = "Notice"
	notice.AnchorPoint = Vector2.new(0.5, 1)
	notice.Position = UDim2.new(0.5, 0, 1, -130) -- above the buttons
	notice.Size = UDim2.fromOffset(360, 36)
	notice.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	notice.TextColor3 = Color3.new(1, 1, 1)
	notice.TextSize = 20
	notice.Visible = false
	notice.Parent = gui

	-- The two buttons at the bottom middle (owner, 2026-12-15). START is grey until the player stands on a party pad as its
	-- host, then green: it starts that pad's run. QUICK PLAY, on its left and smaller, opens the Maps window, and the map picked starts a run for
	-- this player alone, at once, with no pad.
	GameStyle.use()
	local playGui = K.screen("LobbyPlay", 5)
	local row = K.make("Frame", {
		Name = "Buttons",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -24),
		Size = UDim2.fromScale(0.4, 0.1),
		Parent = playGui,
	}, {
		K.make("UIListLayout", {
			FillDirection = Enum.FillDirection.Horizontal,
			HorizontalAlignment = Enum.HorizontalAlignment.Center,
			VerticalAlignment = Enum.VerticalAlignment.Center,
			SortOrder = Enum.SortOrder.LayoutOrder,
			Padding = UDim.new(0, 16),
		}),
	})
	-- QUICK PLAY on the left, smaller than START (owner, 2026-12-15).
	local quick = chunky(row, "QuickPlay", "QUICK PLAY", UDim2.fromScale(0.36, 0.78), "main", 38)
	quick.LayoutOrder = 1
	K.make("UISizeConstraint", { MinSize = Vector2.new(100, 44), MaxSize = Vector2.new(170, 60), Parent = quick })
	local start = chunky(row, "Start", "START", UDim2.fromScale(0.6, 1), "off", 60)
	start.LayoutOrder = 2
	K.make("UISizeConstraint", { MinSize = Vector2.new(130, 48), MaxSize = Vector2.new(240, 78), Parent = start })

	-- The Gold the player has, in the bottom right corner: the number, then the coin. On a touch screen the jump and RUN
	-- buttons are there, so it is in the top right corner.
	local touch = UserInputService.PreferredInput == Enum.PreferredInput.Touch
	local setGold, goldBox = K.money(playGui, {
		icon = Config.CoinFx.Icon,
		anchor = Vector2.new(1, if touch then 0 else 1),
		position = if touch then UDim2.new(1, -16, 0, 6) else UDim2.new(1, -16, 1, -12),
	})
	goldBox.Size = UDim2.fromOffset(180, 45)
	-- The kit puts the icon left of the number; here the number grows leftwards from the coin.
	local coin = goldBox:FindFirstChild("Icon") :: ImageLabel
	coin.AnchorPoint = Vector2.new(1, 0.5)
	coin.Position = UDim2.fromScale(1, 0.5)
	local amount = goldBox:FindFirstChildOfClass("TextLabel") :: TextLabel
	amount.Position = UDim2.fromScale(0, 0.5)
	amount.TextXAlignment = Enum.TextXAlignment.Right
	self.PlayerDataService.Gold:Observe(setGold)

	local hosting = false -- standing on a pad as its host: START works
	local starting = 0 -- counts presses, so an old timeout cannot unlock a newer one
	local function ready()
		starting += 1
		start.Text = "START"
		K.setKind(start, if hosting then "money" else "off")
		quick.Text = "QUICK PLAY"
		K.setKind(quick, "main")
	end
	-- Presses a button: it shows "..." and stays off until the server answers no, the teleport fails, or the server's timeout.
	local function launch(button: TextButton, call: () -> any)
		if button:GetAttribute("Kind") == "off" then
			return
		end
		starting += 1
		local mine = starting
		start.Text = "..."
		quick.Text = "..."
		K.setKind(start, "off")
		K.setKind(quick, "off")
		call():andThen(function(started: boolean)
			if not started then
				ready()
			end
		end):catch(function(err)
			warn(err)
			ready()
		end)
		-- The teleport takes the player away; if it has not by the server's timeout, press again.
		task.delay(Config.Lobby.StartTimeout + 1, function()
			if starting == mine then
				ready()
			end
		end)
	end
	start.Activated:Connect(function()
		launch(start, function()
			return self.LobbyService:Start(Players.LocalPlayer:GetAttribute(Config.Lobby.MapAttribute))
		end)
	end)
	quick.Activated:Connect(function()
		if quick:GetAttribute("Kind") == "off" then
			return
		end
		self.MapController:Pick(function(mapId: string)
			launch(quick, function()
				return self.LobbyService:Play(mapId)
			end)
		end)
	end)

	local latest = 0
	self.LobbyService.Notice:Connect(function(text: string)
		ready() -- a failed teleport: the buttons work again
		latest += 1
		local mine = latest
		notice.Text = text
		notice.Visible = true
		task.delay(4, function()
			if mine == latest then
				notice.Visible = false
			end
		end)
	end)
	self.LobbyService.IsHost:Observe(function(isHost: boolean)
		hosting = isHost == true
		if start.Text == "START" then -- not while a press is under way
			K.setKind(start, if hosting then "money" else "off")
		end
	end)
end

return LobbyController
