local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local Daily = require(ReplicatedStorage.Shared.Daily)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles
local TILE_ICON = "rbxassetid://132612273535044" -- DailyReward_icon_ink (scripts/ASSETS.md)

local WHITE = Color3.new(1, 1, 1)

-- The daily reward window of the lobby: seven days, four over three (day 7 twice as wide), and CLAIM. It opens by itself
-- once when the player comes into the lobby with a reward waiting. The server decides what is given and when
-- (PlayerDataService.ClaimDaily); the client only shows it.
local DailyController = Owl.CreateController({
	Name = "DailyController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function DailyController:OwlStart()
	self.PlayerDataService = Owl.GetService("PlayerDataService")
	local palette = GameStyle.use()
	local hud = K.screen("DailyHud", 5)
	local wins = K.screen("DailyWindows", 20)
	local window = BannerWindow(wins, "Daily Reward", 0.96, 0.6, TILE_ICON, palette.blue)
	local theme = WindowKit.theme(palette.blue)
	window.Paint(theme.back, theme.rim)

	local saved: Daily.Save? = nil -- nil until the server has sent it
	local claiming = false

	local claim: TextButton
	local cards: { { frame: Frame, edge: UIStroke, state: TextLabel } } = {}
	local GAP = 0.016
	local WIDE = (1 - GAP * 5) / 4
	for day, row in Config.Daily do
		local column = (day - 1) % 4
		local x = GAP + column * (WIDE + GAP)
		local y = if day <= 4 then 0.02 else 0.42
		local w = if day == #Config.Daily then WIDE * 2 + GAP else WIDE
		local frame = WindowKit.box(window.Body, x, y, w, 0.37, theme.card, 12, WindowKit.INK, 3)
		WindowKit.label(frame, `DAY {day}`, 0.05, 0.04, 0.9, 0.18, "head", theme.soft)
		local chest = row.Chest and Config.CrestBox.Chests[row.Chest]
		WindowKit.image(frame, if chest then chest.Icon else Config.CoinFx.Icon, 0.5, 0.47, 0.44)
		WindowKit.label(frame, if chest then chest.Title else `{row.Gold} Gold`, 0.05, 0.69, 0.9, 0.15, "body", WHITE)
		local state = WindowKit.label(frame, "", 0.05, 0.84, 0.9, 0.14, "head", WindowKit.GREEN)
		cards[day] = { frame = frame, edge = frame:FindFirstChildOfClass("UIStroke") :: UIStroke, state = state }
	end
	claim = WindowKit.button(window.Body, "CLAIM", 0.33, 0.83, 0.34, 0.15, "money")

	local function ready(): boolean
		return saved ~= nil and Daily.ready(saved, Daily.day(workspace:GetServerTimeNow()))
	end

	local dot: (boolean) -> ()
	local function render()
		local can = ready()
		local taken = Daily.taken(saved and saved.Claims or 0, can, #Config.Daily)
		for day, card in cards do
			local today = can and day == taken + 1
			local done = day <= taken
			card.frame.BackgroundColor3 = if done then theme.dark else theme.card
			card.edge.Color = if today then WindowKit.GOLD elseif done then WindowKit.GREEN else WindowKit.INK
			card.state.Text = if done then "CLAIMED" elseif today then "TODAY" else ""
			card.state.TextColor3 = if today then WindowKit.GOLD else WindowKit.GREEN
		end
		claim.Text = if can then "CLAIM" else "COME BACK TOMORROW"
		K.setKind(claim, if can and not claiming then "money" else "off")
		dot(can)
	end

	local _, setDot = K.tile(hud, "Daily", {
		slot = -1, -- beside the top row of the block of six; below it would cover the crest badge on a phone
		col = 3,
		caption = "Daily",
		icon = TILE_ICON,
		burst = BURST,
		color = palette.blue,
		onClick = function()
			window.Toggle()
			render() -- a new day may have begun since the last look
		end,
	})
	dot = setDot
	render()

	claim.Activated:Connect(function()
		if claiming or not ready() then
			return
		end
		claiming = true
		render()
		local function finished()
			claiming = false
			render()
		end
		self.PlayerDataService:ClaimDaily():andThen(finished):catch(function(err)
			warn(err)
			finished()
		end)
	end)

	local offered = false
	self.PlayerDataService.Daily:Observe(function(value: Daily.Save)
		if value.Claims == nil then
			return -- the data has not loaded yet
		end
		saved = value
		render()
		if not offered then
			offered = true
			if ready() then
				window.Set(true)
			end
		end
	end)
end

return DailyController
