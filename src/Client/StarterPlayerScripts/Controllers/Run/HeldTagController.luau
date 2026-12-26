local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local TAG_COLOR = Color3.fromRGB(255, 170, 0) -- yellow-orange, as a critical hit's number

-- Over the head of every other player the server holds (PartyService:Hold: a level-up choice or an open chest), a
-- yellow-orange line of text instead of a message on the screen (owner, 2026-12-20). The held player has their own
-- screen, so they get no tag. It follows a new character after a Reset.
local HeldTagController = Owl.CreateController({
	Name = "HeldTagController",
})

function HeldTagController:OwlInit()
	self.PartyService = Owl.GetService("PartyService")
	self._tags = {} -- UserId -> { label: string, connection: RBXScriptConnection, gui: BillboardGui? }
end

local function build(head: Instance, label: string): BillboardGui
	local gui = Instance.new("BillboardGui")
	gui.Name = "HeldTag"
	gui.Adornee = head
	local look = Config.Namepad
	gui.Size = UDim2.fromScale(look.Width, look.RoleHeight) -- studs, as the tag under it
	-- above the username and the role tag
	gui.SizeOffset = Vector2.new(0, 0.5 + (look.NameHeight + look.RoleHeight) / look.RoleHeight)
	gui.DistanceLowerLimit = look.Near
	gui.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
	gui.MaxDistance = 150
	local text = Instance.new("TextLabel")
	text.Size = UDim2.fromScale(1, 1)
	text.BackgroundTransparency = 1
	text.Font = Enum.Font.FredokaOne
	text.TextScaled = true
	text.Text = label
	text.TextColor3 = TAG_COLOR
	text.TextStrokeTransparency = 0
	text.Parent = gui
	gui.Parent = head
	return gui
end

function HeldTagController:_put(userId: number, entry, char: Model)
	local head = char:WaitForChild("Head", 5)
	if not head or self._tags[userId] ~= entry then
		return
	end
	if entry.gui then
		entry.gui:Destroy()
	end
	entry.gui = build(head, entry.label)
end

function HeldTagController:_clear(userId: number)
	local entry = self._tags[userId]
	if entry then
		self._tags[userId] = nil
		entry.connection:Disconnect()
		if entry.gui then
			entry.gui:Destroy()
		end
	end
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function HeldTagController:OwlStart()
	local me = Players.LocalPlayer.UserId
	self.PartyService.Held:Observe(function(flat: { any })
		local wanted = {}
		for k = 1, #flat, 2 do
			if flat[k] ~= me then
				wanted[flat[k]] = flat[k + 1]
			end
		end
		for userId, entry in self._tags do
			if wanted[userId] ~= entry.label then
				self:_clear(userId)
			end
		end
		for userId, label in wanted do
			local who = Players:GetPlayerByUserId(userId)
			if who and self._tags[userId] == nil then
				local entry = { label = label }
				entry.connection = who.CharacterAdded:Connect(function(char)
					self:_put(userId, entry, char)
				end)
				self._tags[userId] = entry
				if who.Character then
					task.spawn(self._put, self, userId, entry, who.Character)
				end
			end
		end
	end)
end

return HeldTagController
