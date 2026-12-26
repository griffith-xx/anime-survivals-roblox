local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- A jump request this soon after the last one is the same press still held, not a new one.
local HELD_GAP = 0.1

-- Lobby only (owner, 2026-12-24): Shift turns running on and off and a second jump works in the air, to get round the map faster. A player
-- owns their own character's movement, so this is all on the client; the lobby has nothing to win by moving fast.
local MovementController = Owl.CreateController({
	Name = "MovementController",
})

local function humanoidOf(): Humanoid?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	return if humanoid and humanoid.Health > 0 and humanoid.RootPart then humanoid else nil
end

function MovementController:OwlStart()
	local cfg = Config.Lobby.Movement
	local player = Players.LocalPlayer

	local tracks: { [string]: AnimationTrack } = {} -- of the living character, by Config key
	local function play(name: string)
		if tracks[name] then
			tracks[name]:Play()
		end
	end

	local running = false
	local function pace()
		local humanoid = humanoidOf()
		if humanoid then
			humanoid.WalkSpeed = if running then cfg.RunSpeed else cfg.WalkSpeed
		end
	end

	local actions = Owl.Util.Action.CreateActionMap({
		Name = "LobbyMovement",
		Priority = Enum.ContextActionPriority.High.Value, -- over shift lock, which also wants Shift
		Actions = {
			Run = { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift },
		},
	})
	actions:Bind("Run", function(state: string)
		if state == "Begin" then
			running = not running
			pace()
		end
	end)
	actions:Enable()
	-- the on-screen button of a touch device; OwlAction has no title of its own for it
	local ContextActionService = game:GetService("ContextActionService")
	ContextActionService:SetTitle(actions._casNames.Run, "RUN")
	-- It stands over the jump button: Roblox's own place for it lies across the jump button.
	task.spawn(function()
		if not UserInputService.TouchEnabled then
			return -- no touch screen, so no button
		end
		local button = ContextActionService:GetButton(actions._casNames.Run)
		while not button do -- Roblox makes it a moment after the bind
			task.wait(0.1)
			button = ContextActionService:GetButton(actions._casNames.Run)
		end
		local jump = player
			:WaitForChild("PlayerGui")
			:WaitForChild("TouchGui")
			:WaitForChild("TouchControlFrame")
			:WaitForChild("JumpButton") :: GuiObject
		local function place()
			local above = Vector2.new((jump.AbsoluteSize.X - button.AbsoluteSize.X) / 2, -button.AbsoluteSize.Y - 8)
			local at = jump.AbsolutePosition + above - (button.Parent :: GuiObject).AbsolutePosition
			button.Position = UDim2.fromOffset(at.X, at.Y)
		end
		jump:GetPropertyChangedSignal("AbsolutePosition"):Connect(place)
		place()
	end)

	local jumped = false -- the second jump is used up until the player lands
	local function watch(character: Model)
		jumped = false
		local humanoid = character:WaitForChild("Humanoid") :: Humanoid
		character:WaitForChild("HumanoidRootPart")
		pace() -- running stays on over a respawn
		humanoid.UseJumpPower, humanoid.JumpPower = true, cfg.JumpPower
		table.clear(tracks)
		local animator = humanoid:WaitForChild("Animator") :: Animator
		for name, id in Config.Lobby.MovementAnimations do
			local animation = Instance.new("Animation")
			animation.AnimationId = id
			tracks[name] = animator:LoadAnimation(animation)
		end
		humanoid.StateChanged:Connect(function(_, state: Enum.HumanoidStateType)
			if state == Enum.HumanoidStateType.Landed or state == Enum.HumanoidStateType.Running then
				jumped = false
				if tracks.Jump then
					tracks.Jump:Stop()
					tracks.DoubleJump:Stop()
				end
			elseif state == Enum.HumanoidStateType.Jumping and not jumped then
				play("Jump") -- the second jump also passes through Jumping, with `jumped` already set
			end
		end)
		-- The idle goes into Roblox's own Animate script, so emotes and moving still take over from it. Last: a
		-- character without that script waits here and keeps everything above.
		for _, animation in character:WaitForChild("Animate"):WaitForChild("idle"):GetChildren() do
			if animation:IsA("Animation") then
				animation.AnimationId = Config.Lobby.IdleAnimation
			end
		end
	end
	player.CharacterAdded:Connect(watch)
	if player.Character then
		task.spawn(watch, player.Character)
	end

	-- The run animation while running is on and the player is moving on the ground.
	RunService.Heartbeat:Connect(function()
		local track = tracks.Run
		if track == nil then
			return
		end
		local humanoid = humanoidOf()
		local on = running
			and humanoid ~= nil
			and humanoid.MoveDirection.Magnitude > 0.1
			and humanoid:GetState() == Enum.HumanoidStateType.Running
		if on ~= track.IsPlaying then
			if on then
				track:Play()
			else
				track:Stop()
			end
		end
	end)

	-- JumpRequest is every device's jump button, and it keeps firing while the button is held.
	local lastRequest = 0
	UserInputService.JumpRequest:Connect(function()
		local now = os.clock()
		local held = now - lastRequest < HELD_GAP
		lastRequest = now
		local humanoid = humanoidOf()
		if held or jumped or humanoid == nil then
			return
		end
		local state = humanoid:GetState()
		if state ~= Enum.HumanoidStateType.Freefall and state ~= Enum.HumanoidStateType.Jumping then
			return
		end
		jumped = true
		if tracks.Jump then
			tracks.Jump:Stop()
		end
		play("DoubleJump")
		local root = humanoid.RootPart :: BasePart
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, cfg.DoubleJumpSpeed, velocity.Z)
	end)
end

return MovementController
