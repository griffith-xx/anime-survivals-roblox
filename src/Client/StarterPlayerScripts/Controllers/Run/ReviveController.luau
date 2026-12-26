local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local GameStyle = require(ReplicatedStorage.Shared.GameStyle)
local K = require(ReplicatedStorage.Shared.KitUI)
local WindowKit = require(ReplicatedStorage.Shared.WindowKit)

local WHITE = Color3.new(1, 1, 1)
local ICON = "rbxassetid://110893436757013" -- GamepassRevive_icon_ink

-- The revive panel of a player who is down: REVIVE (a token held, or the product's price) and, when the whole party is
-- down and the run waits, the seconds left and GIVE UP. The server decides who may revive and does it
-- (PartyService.Offer, Revive); a purchase that arrives while down is used by the server at once.
local ReviveController = Owl.CreateController({
	Name = "ReviveController",
})

-- Built in OwlStart, not a player hook (MISTAKE.md 3).
function ReviveController:OwlStart()
	self.PartyService = Owl.GetService("PartyService")
	self.PurchaseService = Owl.GetService("PurchaseService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	local palette = GameStyle.use()
	local theme = WindowKit.navy(palette.green)
	local gui = K.screen("Revive", 15)
	gui.Enabled = false

	local panel = Instance.new("Frame")
	panel.AnchorPoint = Vector2.new(0.5, 0.5)
	panel.Position = UDim2.fromScale(0.5, 0.62)
	panel.Size = UDim2.fromOffset(460, 170)
	WindowKit.dress(panel, theme.back, 14, theme.rim, 3)
	panel.Parent = gui
	local icon = Instance.new("ImageButton") -- a second REVIVE button, it looks like one
	icon.AnchorPoint = Vector2.new(0, 0.5)
	icon.Position = UDim2.new(0, 12, 0.5, 0)
	icon.Size = UDim2.fromOffset(128, 128)
	icon.BackgroundTransparency = 1
	icon.Image = ICON
	icon.Parent = panel
	local title = WindowKit.label(panel, "", 0.34, 0.05, 0.62, 0.2, "head", WHITE)
	local revive = WindowKit.button(panel, "REVIVE", 0.45, 0.68, 0.4, 0.26, "tabOff")
	local giveUp = WindowKit.button(panel, "GIVE UP", 0.34, 0.28, 0.62, 0.36, "money")

	local offer: { can: boolean?, ends: number? } = {}
	local tokens = 0
	local state = "Waiting"
	local price: number? = nil

	local function render()
		gui.Enabled = state == "Running" and offer.can == true
		-- GIVE UP is the main button (the owner's call); with the party still up there is none, and REVIVE takes its place.
		local alone = offer.ends == nil
		giveUp.Visible = not alone
		revive.Position = if alone then giveUp.Position else UDim2.fromScale(0.45, 0.68)
		revive.Size = if alone then giveUp.Size else UDim2.fromScale(0.4, 0.26)
		K.setKind(revive, if alone then "money" else "tabOff")
		revive.Text = if tokens > 0 then `REVIVE (free, {tokens} left)` else `REVIVE {K.ROBUX}{price or "..."}`
	end

	self.PartyService.Offer:Observe(function(value)
		offer = value
		render()
	end)
	self.PurchaseService.Tokens:Observe(function(value: number)
		tokens = value
		render()
	end)
	self.RunDirectorService.State:Observe(function(value: string)
		state = value
		render()
	end)

	local id = Config.Products.Revive.ProductId
	if id ~= 0 then
		task.spawn(function()
			local ok, info =
				pcall(MarketplaceService.GetProductInfoAsync, MarketplaceService, id, Enum.InfoType.Product)
			if ok then
				price = info.PriceInRobux
				render()
			end
		end)
	end

	local function buy()
		if tokens > 0 then
			self.PartyService:Revive():catch(warn)
		elseif id ~= 0 then
			self.PartyService:Buying(true):catch(warn)
			MarketplaceService:PromptProductPurchase(Players.LocalPlayer, id)
		end
	end
	revive.Activated:Connect(buy)
	icon.Activated:Connect(buy)
	-- Closed without buying: the wait goes back to short. A purchase is handled by the server (PurchaseService).
	MarketplaceService.PromptProductPurchaseFinished:Connect(function(userId, productId, bought)
		if userId == Players.LocalPlayer.UserId and productId == id and not bought then
			self.PartyService:Buying(false):catch(warn)
		end
	end)
	giveUp.Activated:Connect(function()
		self.PartyService:GiveUp():catch(warn)
	end)

	-- The countdown, by the server's clock. OnUpdate is one-shot without an Interval.
	Owl.Util.Scheduler:OnRender(function()
		if gui.Enabled then
			local left = offer.ends and math.max(0, math.ceil(offer.ends - workspace:GetServerTimeNow()))
			title.Text = if left then `REVIVE? {left}` else "YOU ARE DOWN"
		end
	end, { Interval = 0.2 })
end

return ReviveController
