local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

local START_Y = 1.5

-- A gold coin for each kill that paid Gold: it pops up where the enemy died and flies to this player, wherever that
-- was. It only shows what the server counts (RewardService), so a coin that is not drawn loses nothing.
local CoinController = Owl.CreateController({
	Name = "CoinController",
})

function CoinController:OwlInit()
	self.RewardService = Owl.GetService("RewardService")
	self.RunDirectorService = Owl.GetService("RunDirectorService")
	self._flying = {} -- { part, from, t }
	self._paused = false
end

function CoinController:OwlStart()
	local folder = Instance.new("Folder")
	folder.Name = "Coins"
	folder.Parent = workspace

	local fx = Config.CoinFx
	-- The owner's coin model (Assets/Coin): one textured MeshPart, its face along Z.
	local model = ReplicatedStorage:WaitForChild("Assets"):WaitForChild("Coin"):WaitForChild("Coin")
	local template = (model:FindFirstChildWhichIsA("MeshPart", true) :: MeshPart):Clone()
	template.Name = "Coin"
	template.Size *= fx.Size / template.Size.X
	template.Anchored = true
	template.CanCollide = false
	template.CanQuery = false
	template.CanTouch = false
	template.CastShadow = false

	-- In SoundService, so the Settings SFX switch mutes it with the rest (SettingsWindow).
	if Config.Sound.Coin ~= "" then
		local sound = Instance.new("Sound")
		sound.Name = "Coin"
		sound.SoundId = Config.Sound.Coin
		sound.Volume = Config.Sound.Volume
		sound.Parent = SoundService
		self._sound = sound
	end

	self.RunDirectorService.Paused:Observe(function(paused: boolean)
		self._paused = paused == true
	end)
	self.RewardService.Coins:Connect(function(spots: { number })
		for k = 1, #spots, 2 do
			if #self._flying >= fx.Max then
				break
			end
			local from = Vector3.new(spots[k], START_Y, spots[k + 1])
			local part = template:Clone()
			part.CFrame = CFrame.new(from)
			part.Parent = folder
			table.insert(self._flying, { part = part, from = from, t = 0 })
		end
	end)

	local last = os.clock()
	Owl.Util.Scheduler:OnRender(function()
		local now = os.clock()
		if not self._paused then
			self:_fly(now - last)
		end
		last = now
	end, { Interval = 0 })
end

function CoinController:_fly(dt: number)
	local fx = Config.CoinFx
	local flying = self._flying
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	for i = #flying, 1, -1 do
		local coin = flying[i]
		coin.t += dt
		-- The previous t, so the frame that reaches the player is drawn before the coin goes (MISTAKE.md 14).
		if root and coin.t - dt < fx.Seconds then
			local progress = math.min(coin.t / fx.Seconds, 1)
			local alpha = TweenService:GetValue(progress, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			local at = coin.from:Lerp(root.Position, alpha) + Vector3.new(0, math.sin(progress * math.pi) * fx.Pop, 0)
			coin.part.CFrame = CFrame.new(at) * CFrame.Angles(0, coin.t * 12, 0)
		else
			if self._sound then
				self._sound:Play()
			end
			coin.part:Destroy()
			flying[i] = flying[#flying]
			flying[#flying] = nil
		end
	end
end

return CoinController
