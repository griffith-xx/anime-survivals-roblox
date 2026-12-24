local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local Config = require(ReplicatedStorage.Shared.Config)

-- A jump request this soon after the last one is the same press still held, not a new one.
local HELD_GAP = 0.1

-- Lobby only (owner, 2026-12-24): Q dashes, Shift turns running on and off and a second jump works in the air, to get round the map faster. A player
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

	local readyAt = 0
	local push: LinearVelocity? -- the force of the latest dash
	local function dash()
		local humanoid = humanoidOf()
		if humanoid == nil or os.clock() < readyAt then
			return
		end
		readyAt = os.clock() + cfg.DashCooldown
		local root = humanoid.RootPart :: BasePart
		-- where the player is steering, else where the character looks
		local way = humanoid.MoveDirection
		if way.Magnitude < 0.1 then
			way = root.CFrame.LookVector * Vector3.new(1, 0, 1)
		end
		push = Instance.new("LinearVelocity")
		push.Attachment0 = root:FindFirstChild("RootAttachment") :: Attachment
		push.ForceLimitMode = Enum.ForceLimitMode.PerAxis
		-- A dash in the air holds its height and flies straight; on the ground gravity and jumps are left alone.
		local airborne = humanoid.FloorMaterial == Enum.Material.Air
		push.MaxAxesForce = Vector3.new(1e6, if airborne then 1e6 else 0, 1e6)
		push.VectorVelocity = Vector3.new(way.X, 0, way.Z).Unit * cfg.DashSpeed
		push.Parent = root
		task.delay(cfg.DashSeconds, push.Destroy, push)
		play("Dash")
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
			Dash = { Enum.KeyCode.Q },
			Run = { Enum.KeyCode.LeftShift, Enum.KeyCode.RightShift },
		},
	})
	actions:Bind("Dash", function(state: string)
		if state == "Begin" then
			dash()
		end
	end)
	actions:Bind("Run", function(state: string)
		if state == "Begin" then
			running = not running
			pace()
		end
	end)
	actions:Enable()
	-- the on-screen buttons of a touch device; OwlAction has no title of its own for them
	local ContextActionService = game:GetService("ContextActionService")
	ContextActionService:SetTitle(actions._casNames.Dash, "DASH")
	ContextActionService:SetTitle(actions._casNames.Run, "RUN")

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
		if push then
			push.MaxAxesForce = Vector3.new(1e6, 0, 1e6) -- a second jump during a dash still goes up
		end
		local root = humanoid.RootPart :: BasePart
		humanoid:ChangeState(Enum.HumanoidStateType.Jumping)
		local velocity = root.AssemblyLinearVelocity
		root.AssemblyLinearVelocity = Vector3.new(velocity.X, cfg.DoubleJumpSpeed, velocity.Z)
	end)
end

return MovementController
