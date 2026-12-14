local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Placeholder look: the lobby screens are not designed yet (GAME_DESIGN.md). The Play button is a stud-ui kit one.
local LobbyController = Owl.CreateController({
	Name = "LobbyController",
})

function LobbyController:OwlInit()
	self.LobbyService = Owl.GetService("LobbyService")
	self.PlayerDataService = Owl.GetService("PlayerDataService")
end

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function LobbyController:OwlStart()
	local gui = Instance.new("ScreenGui")
	gui.Name = "Lobby"
	gui.ResetOnSpawn = false
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	local start = Instance.new("TextButton")
	start.Name = "Start"
	start.AnchorPoint = Vector2.new(0.5, 1)
	start.Position = UDim2.new(0.5, 0, 1, -160) -- above the Play button
	start.Size = UDim2.fromOffset(200, 56)
	start.BackgroundColor3 = Color3.fromRGB(70, 140, 90)
	start.TextColor3 = Color3.new(1, 1, 1)
	start.TextSize = 28
	start.Text = "Start"
	start.Visible = false
	start.Parent = gui

	local notice = Instance.new("TextLabel")
	notice.Name = "Notice"
	notice.AnchorPoint = Vector2.new(0.5, 1)
	notice.Position = UDim2.new(0.5, 0, 1, -228)
	notice.Size = UDim2.fromOffset(360, 36)
	notice.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	notice.TextColor3 = Color3.new(1, 1, 1)
	notice.TextSize = 20
	notice.Visible = false
	notice.Parent = gui

	-- Play: a big button at the bottom middle that starts a run for this player alone.
	GameStyle.use()
	local playGui = K.screen("LobbyPlay", 5)
	local play = K.button(playGui, "Play", "PLAY", UDim2.fromScale(0.26, 0.125), "money") -- "money" is the kit's green
	play.AnchorPoint = Vector2.new(0.5, 1)
	play.Position = UDim2.new(0.5, 0, 1, -24)
	play.Face.Label.UITextSizeConstraint.MaxTextSize = 90 -- the kit caps a button label at 40
	play.Face.Label.Size = UDim2.fromScale(0.8, 0.62)
	K.make("UISizeConstraint", { MinSize = Vector2.new(180, 58), MaxSize = Vector2.new(330, 104), Parent = play })
	K.shine(play.Face, 3, 0.5)

	-- A chunky look like the Settings tile: a dark lip under a rounder face (K.setKind recolours the lip), studs and a
	-- gloss band.
	local face = play.Face
	local round = UDim.new(0.2, 0)
	face.Size = UDim2.new(1, 0, 1, -8)
	face.UICorner.CornerRadius = round
	face.Edge.UICorner.CornerRadius = round
	K.make("Frame", {
		Name = "Lip",
		BorderSizePixel = 0,
		Size = UDim2.fromScale(1, 1),
		ZIndex = play.ZIndex,
		Parent = play,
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
	K.setKind(play, "money")
	-- The Gold the player has, in the bottom right corner: the number, then the coin.
	local setGold, goldBox = K.money(playGui, {
		icon = Config.CoinFx.Icon,
		anchor = Vector2.new(1, 1),
		position = UDim2.new(1, -16, 1, -12),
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

	local starting = 0 -- counts presses, so an old timeout cannot unlock a newer one
	local function ready()
		starting += 1
		play.Text = "PLAY"
		K.setKind(play, "money")
	end
	play.Activated:Connect(function()
		if play:GetAttribute("Kind") == "off" then
			return
		end
		starting += 1
		local mine = starting
		play.Text = "..."
		K.setKind(play, "off")
		self.LobbyService
			:Play(Players.LocalPlayer:GetAttribute(Config.Lobby.MapAttribute))
			:andThen(function(started: boolean)
				if not started then
					ready()
				end
			end)
			:catch(function(err)
				warn(err)
				ready()
			end)
		-- The teleport takes the player away; if it has not by the server's timeout, press again.
		task.delay(Config.Lobby.StartTimeout + 1, function()
			if starting == mine then
				ready()
			end
		end)
	end)

	local latest = 0
	self.LobbyService.Notice:Connect(function(text: string)
		ready() -- a failed teleport: Play and Start work again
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
		start.Visible = isHost == true
	end)
	start.Activated:Connect(function()
		self.LobbyService:Start(Players.LocalPlayer:GetAttribute(Config.Lobby.MapAttribute)):catch(warn)
	end)
end

return LobbyController
