local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local BannerWindow = require(ReplicatedStorage.Shared.BannerWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local BURST = "rbxassetid://138752564928244" -- the light rays turning behind the icon, the same as the other tiles
local ICON = "rbxassetid://124943051579644" -- Shop_icon_ink (scripts/ASSETS.md)
local GIFT = "rbxassetid://137687938010210" -- Gift_icon_ink
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)

-- What each pass's banner looks like: its colour, the pass's picture (scripts/ASSETS.md) and how round its corners are cut
-- (the VIP picture is a circle on white, the other a full square).
type Look = { color: Color3, art: string, corner: UDim }
local LOOK: { [string]: Look } = {
	VIP = { color = Color3.fromRGB(255, 170, 0), art = "rbxassetid://77914761453814", corner = UDim.new(0.5, 0) },
	SecondCrest = {
		color = Color3.fromRGB(245, 200, 40),
		art = "rbxassetid://117563112361442",
		corner = UDim.new(0.18, 0),
	},
}

-- One pass as a wide banner: a colour that darkens downwards inside a glowing edge, faint pictures behind, the name and
-- what it gives at the left, the price pill under them and the picture at the right. Returns the pill, its text and the
-- card.
local function banner(parent: Instance, y: number, h: number, pass: any, look: Look)
	local glow = WindowKit.box(parent, 0.02, y, 0.96, h, BLACK, 14, look.color, 8)
	glow.BackgroundTransparency = 1
	local halo = glow:FindFirstChildOfClass("UIStroke") :: UIStroke
	halo.Transparency = 0.6

	local card = WindowKit.box(parent, 0.02, y, 0.96, h, WHITE, 14, WindowKit.INK, 3)
	card.ZIndex = 2
	local shade = Instance.new("UIGradient")
	shade.Rotation = 90
	shade.Color = ColorSequence.new(look.color, look.color:Lerp(BLACK, 0.82))
	shade.Parent = card

	-- Kept well inside the card: ClipsDescendants does not clip a turned picture.
	local function picture(x: number, down: number, size: number, turn: number): ImageLabel
		local out = WindowKit.image(card, look.art, x, down, size)
		out.Rotation = turn
		local corner = Instance.new("UICorner")
		corner.CornerRadius = look.corner
		corner.Parent = out
		return out
	end
	for i, x in { 0.38, 0.54, 0.67 } do
		local faint = picture(x, if i == 2 then 0.3 else 0.68, 0.36, if i == 2 then 18 else -18)
		faint.ImageTransparency = 0.85
		faint.ZIndex = 1
	end
	local art = picture(0.84, 0.5, 0.84, 6)
	local edge = Instance.new("UIStroke")
	edge.Color = WindowKit.INK
	edge.Thickness = 3
	edge.Parent = art

	local name = WindowKit.label(card, pass.Title, 0.03, 0.07, 0.56, 0.3, "title", WHITE)
	name.TextXAlignment = Enum.TextXAlignment.Left
	local about = WindowKit.label(card, pass.Description, 0.03, 0.39, 0.56, 0.27, "body", WHITE)
	about.TextXAlignment = Enum.TextXAlignment.Left
	about.TextYAlignment = Enum.TextYAlignment.Top

	local pill = Instance.new("TextButton")
	pill.Name = "Buy"
	pill.Text = ""
	pill.Position = UDim2.fromScale(0.03, 0.69)
	pill.Size = UDim2.fromScale(0.17, 0.25)
	pill.ZIndex = 2
	WindowKit.dress(pill, WHITE, 999, WindowKit.INK, 3) -- a radius past half the height: a pill
	local shine = Instance.new("UIGradient")
	shine.Rotation = 90
	shine.Color = ColorSequence.new(look.color:Lerp(WHITE, 0.45), look.color)
	shine.Parent = pill
	pill.Parent = card
	local text = WindowKit.label(pill, "", 0.08, 0.1, 0.84, 0.8, "head", WHITE)

	return pill, text, card
end

-- The list a gift is picked from: the other players of this server. Returns `open(key, title)` for one pass.
local function giftWindow(service: any, accent: Color3): (string, string) -> ()
	local gui = K.screen("PassGift", 21) -- over the Passes window
	local window = BannerWindow(gui, "Gift", 0.7, 0.5, GIFT, accent)
	local theme = WindowKit.theme(accent)
	window.Paint(theme.back, theme.rim)
	local heading = WindowKit.label(window.Body, "", 0.04, 0.02, 0.92, 0.14, "head", WHITE)
	local list = WindowKit.grid(window.Body, 0.04, 0.2, 0.92, 0.77, 1, 8, 0, theme.line)
	local note = WindowKit.label(window.Body, "", 0.1, 0.45, 0.8, 0.12, "body", theme.soft)
	local asked = 0 -- an answer to an older opening is dropped

	local function row(key: string, target: any)
		local frame = Instance.new("Frame")
		WindowKit.dress(frame, theme.card, 10, WindowKit.INK, 3)
		local name = WindowKit.label(frame, target.name, 0.04, 0.2, 0.62, 0.6, "head", WHITE)
		name.TextXAlignment = Enum.TextXAlignment.Left
		local kind = if target.owned then "off" else "money"
		local give = WindowKit.button(frame, if target.owned then "HAS IT" else "GIFT", 0.69, 0.14, 0.28, 0.72, kind)
		if not target.owned then
			give.Activated:Connect(function()
				window.Set(false)
				service
					:Gift(key, target.id)
					:andThen(function(ok: boolean)
						if not ok then
							K.toast("That gift cannot be sent now", "bad")
						end
					end)
					:catch(warn)
			end)
		end
		frame.Parent = list
	end

	return function(key: string, title: string)
		asked += 1
		local mine = asked
		heading.Text = `Give {title} to:`
		for _, child in list:GetChildren() do
			if child:IsA("Frame") then
				child:Destroy()
			end
		end
		note.Text = "..."
		window.Set(true)
		service
			:GiftTargets(key)
			:andThen(function(targets)
				if mine ~= asked then
					return
				end
				note.Text = if #targets == 0 then "No other player is in this server" else ""
				for _, target in targets do
					row(key, target)
				end
			end)
			:catch(warn)
	end
end

-- The game passes of the lobby (Config.Products.Passes): a banner for each with its price, or OWNED, and a gift button
-- beside it that buys the pass for another player of the server. A pass with no id yet is left out, and with none at all
-- there is no tile. What a pass gives is the server's (PurchaseService).
local PassController = Owl.CreateController({
	Name = "PassController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function PassController:OwlStart()
	self.PurchaseService = Owl.GetService("PurchaseService")
	local sold = {}
	for key, pass in Config.Products.Passes do
		if pass.Id ~= 0 then
			table.insert(sold, { key = key, pass = pass })
		end
	end
	if #sold == 0 then
		return
	end
	table.sort(sold, function(a, b)
		return a.pass.Order < b.pass.Order
	end)

	local palette = GameStyle.use()
	local hud = K.screen("PassHud", 5)
	local wins = K.screen("PassWindows", 20)
	local window = BannerWindow(wins, "Passes", 1.1, 0.62, ICON, palette.violet)
	local theme = WindowKit.theme(palette.violet)
	window.Paint(theme.back, theme.rim)

	local openGift = giftWindow(self.PurchaseService, palette.violet)
	self.PurchaseService.Notice:Connect(function(line: string)
		K.toast(line, "good")
	end)

	local cards = {}
	local GAP = 0.04
	local height = (1 - GAP * (#sold + 1)) / #sold
	for i, entry in sold do
		local y = GAP + (i - 1) * (height + GAP)
		local pill, text, card = banner(window.Body, y, height, entry.pass, LOOK[entry.key])
		if entry.pass.GiftId ~= 0 then
			local gift = Instance.new("TextButton")
			gift.Name = "Gift"
			gift.Text = ""
			gift.AnchorPoint = Vector2.new(0, 0.5)
			gift.Position = UDim2.fromScale(0.215, 0.815) -- beside the price pill
			gift.Size = UDim2.fromScale(0.3, 0.3) -- about 44 px on a phone, the smallest easy tap
			gift.SizeConstraint = Enum.SizeConstraint.RelativeYY
			gift.ZIndex = 3
			WindowKit.dress(gift, WHITE, 10, WindowKit.INK, 3)
			local shine = Instance.new("UIGradient") -- the window's violet, so it stands out on a gold card
			shine.Rotation = 90
			shine.Color = ColorSequence.new(palette.violet:Lerp(WHITE, 0.45), palette.violet)
			shine.Parent = gift
			WindowKit.image(gift, GIFT, 0.5, 0.5, 0.86)
			gift.Parent = card
			gift.Activated:Connect(function()
				openGift(entry.key, entry.pass.Title)
			end)
		end
		cards[entry.key] = { pill = pill, text = text, price = nil :: number? }
	end

	local owned: { [string]: boolean } = {}
	for _, entry in sold do
		cards[entry.key].pill.Activated:Connect(function()
			if not owned[entry.key] then
				MarketplaceService:PromptGamePassPurchase(Players.LocalPlayer, entry.pass.Id)
			end
		end)
	end
	local function render()
		for key, card in cards do
			card.text.Text = if owned[key] then "OWNED" else `{K.ROBUX} {card.price or "..."}`
			card.pill.BackgroundTransparency = if owned[key] then 0.5 else 0
		end
	end
	render()
	self.PurchaseService.Passes:Observe(function(value: { [string]: boolean })
		owned = value
		render()
	end)
	for _, entry in sold do
		task.spawn(function()
			local ok, info =
				pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, entry.pass.Id, Enum.InfoType.GamePass)
			if ok then
				cards[entry.key].price = info.PriceInRobux
				render()
			end
		end)
	end

	K.tile(hud, "Passes", {
		slot = 0,
		col = 3, -- under the Daily tile
		caption = "Passes",
		icon = ICON,
		burst = BURST,
		color = palette.violet,
		onClick = function()
			window.Toggle()
		end,
	})
end

return PassController
