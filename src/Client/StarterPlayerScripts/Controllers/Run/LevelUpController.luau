local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)
local LevelUpWindow = require(ReplicatedStorage.Shared.LevelUpWindow)

local TAG_COLOR = Color3.fromRGB(255, 170, 0) -- yellow-orange, as a critical hit's number
local TAG_WIDTH, TAG_HEIGHT = 180, 18 -- pixels
local NAMEPAD_HEIGHT = 34 -- pixels of NamepadService's username (20) and role tag (14): the tag goes above them

-- The screen itself is Shared/LevelUpWindow; this controller only passes the server's offers to it and the pick back.
local LevelUpController = Owl.CreateController({
	Name = "LevelUpController",
})

function LevelUpController:OwlInit()
	self.LevelUpService = Owl.GetService("LevelUpService")
	self._deadline = 0
end

-- Built in OwlStart, not a player hook: hooks can run before OwlInit sets the proxies (MISTAKE.md 3).
function LevelUpController:OwlStart()
	local plr = Players.LocalPlayer
	-- Tell the server whether level-ups are to be picked for this player (the Auto level-up switch of Settings).
	local function sendAuto()
		self.LevelUpService:SetAuto(if plr:GetAttribute(Config.Pref.Auto) == true then 1 else 0):catch(warn)
	end
	sendAuto()
	plr:GetAttributeChangedSignal(Config.Pref.Auto):Connect(sendAuto)
	local window = LevelUpWindow()

	-- Shows the offers for `seconds`; a pick hides the screen and goes to the server.
	local function show(offers, seconds: number)
		window.Show(offers, seconds, function(index: number)
			window.Hide()
			-- A refused call must not leave the chooser without a screen while everyone waits.
			local function again()
				local left = self._deadline - os.clock()
				if left > 0 then
					show(offers, left)
				end
			end
			self.LevelUpService:Choose(index):andThen(function(ok)
				if not ok then
					again()
				end
			end, function(err)
				warn(err)
				again()
			end)
		end)
	end

	self.LevelUpService.Offered:Connect(function(offers, seconds: number)
		self._deadline = os.clock() + seconds
		show(offers, seconds)
	end)

	-- Over the head of the player who is choosing (owner, 2026-12-20), in place of a line of text on the screen. The
	-- chooser themselves has the cards, so they get no tag. It sits over the Namepad (NamepadService), role tag included.
	local tag: BillboardGui? = nil
	local tagConnection: RBXScriptConnection? = nil
	local chooser = 0
	local function clearTag()
		if tag then
			tag:Destroy()
			tag = nil
		end
		if tagConnection then
			tagConnection:Disconnect()
			tagConnection = nil
		end
	end
	local function putTag(char: Model, userId: number)
		local head = char:WaitForChild("Head", 5)
		if not head or chooser ~= userId then
			return
		end
		if tag then
			tag:Destroy()
		end
		local gui = Instance.new("BillboardGui")
		gui.Name = "Choosing"
		gui.Adornee = head
		gui.Size = UDim2.fromOffset(TAG_WIDTH, TAG_HEIGHT)
		gui.SizeOffset = Vector2.new(0, 0.5 + NAMEPAD_HEIGHT / TAG_HEIGHT)
		gui.StudsOffsetWorldSpace = Vector3.new(0, 1.8, 0)
		gui.MaxDistance = 150
		local text = Instance.new("TextLabel")
		text.Size = UDim2.fromScale(1, 1)
		text.BackgroundTransparency = 1
		text.Font = Enum.Font.FredokaOne
		text.TextScaled = true
		text.Text = "Choosing..."
		text.TextColor3 = TAG_COLOR
		text.TextStrokeTransparency = 0
		text.Parent = gui
		gui.Parent = head
		tag = gui
	end

	self.LevelUpService.Choosing:Observe(function(userId: number)
		chooser = userId
		clearTag()
		if userId == 0 then
			window.Hide()
			return
		end
		local who = if userId ~= plr.UserId then Players:GetPlayerByUserId(userId) else nil
		if who then
			tagConnection = who.CharacterAdded:Connect(function(char)
				putTag(char, userId)
			end)
			if who.Character then
				task.spawn(putTag, who.Character, userId)
			end
		end
	end)

	Owl.Util.Scheduler:Every(0.2, window.Tick, { BudgetCost = 0.1 })
end

return LevelUpController
