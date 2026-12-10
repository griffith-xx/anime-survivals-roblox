-- ChestBox: treasure-chest slot reveal (1, 3 or 5 prizes), in the spirit of survivor-game chests. Own art from the kit.
-- ReplicatedStorage.Shared.ChestBox (ModuleScript, next to KitUI). Client only: it SHOWS a result.
-- In a real game the server rolls tier and prizes; pass them through o.roll.
--   local chest = ChestBox(K, gui, { icon, rays, coin, prizes = {{icon, text, color, cash}}, tiers = {{count, weight, name, color}},
--                                    onDone = function(totalCash, wonPrizes) end, roll = optional function() -> tier, prizes })
--   chest.Open()  chest.Roll(forcedTierIndex?)  chest.Skip()

local function pickTier(tiers, r: number): number
	local total = 0
	for _, t in tiers do
		total += t.weight
	end
	local x = r * total
	for i, t in tiers do
		x -= t.weight
		if x < 0 then
			return i
		end
	end
	return #tiers
end
do
	local t = { { weight = 3 }, { weight = 1 } }
	assert(
		pickTier(t, 0) == 1 and pickTier(t, 0.74) == 1 and pickTier(t, 0.75) == 2 and pickTier(t, 1) == 2,
		"pickTier"
	)
end

return function(K: any, gui: ScreenGui, o: any)
	local win =
		K.window(gui, "ChestBox", "TREASURE", 0.78, 1.3, { color = Color3.fromRGB(130, 50, 255), icon = o.icon })
	local body = win.Body
	local board =
		K.make("Frame", { Name = "Board", Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Parent = body })
	K.block(board, Color3.fromRGB(40, 30, 90), 10, 3)

	local rays = K.make("ImageLabel", {
		Name = "Rays",
		Image = o.rays,
		BackgroundTransparency = 1,
		ImageTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(1.7, 1.7),
		SizeConstraint = Enum.SizeConstraint.RelativeYY,
		ZIndex = 2,
		Parent = board,
	})
	K.spin(rays, 25)

	local chest = K.make("ImageLabel", {
		Name = "Chest",
		Image = o.icon,
		BackgroundTransparency = 1,
		ScaleType = Enum.ScaleType.Fit,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(0.42, 0.55),
		ZIndex = 3,
		Parent = board,
	})

	local head = K.label(board, "OPEN THE CHEST!", UDim2.fromScale(0.9, 0.11), "head", Color3.new(1, 1, 1))
	head.AnchorPoint, head.Position, head.ZIndex = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.025), 8
	local money = K.label(board, "", UDim2.fromScale(0.6, 0.09), "head", Color3.fromRGB(255, 225, 60))
	money.AnchorPoint, money.Position, money.ZIndex = Vector2.new(0.5, 0), UDim2.fromScale(0.5, 0.14), 8

	local reelHolder = K.make("Frame", {
		Name = "Reels",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.51),
		Size = UDim2.fromScale(0.96, 0.52),
		ZIndex = 5,
		Parent = board,
	})
	K.make("UIListLayout", {
		FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Center,
		Padding = UDim.new(0.015, 0),
		Parent = reelHolder,
	})

	local button = K.button(board, "Open", "OPEN", UDim2.fromScale(0.34, 0.16), "money")
	button.AnchorPoint, button.Position, button.ZIndex = Vector2.new(0.5, 1), UDim2.fromScale(0.5, 0.975), 9

	local busy, skip = false, false

	-- waits, but returns at once when the player skips
	local function pause(sec: number)
		local till = os.clock() + sec
		while not skip and os.clock() < till do
			task.wait()
		end
	end

	local function rain(n: number)
		for _ = 1, n do
			local x, s = math.random(), math.random(5, 9) / 100
			local c = K.make("ImageLabel", {
				Image = o.coin,
				BackgroundTransparency = 1,
				SizeConstraint = Enum.SizeConstraint.RelativeYY,
				Size = UDim2.fromScale(s, s),
				Position = UDim2.fromScale(x, -0.15),
				Rotation = math.random(-40, 40),
				ZIndex = 7,
				Parent = board,
			})
			local fall = K.tween(
				c,
				math.random(9, 18) / 10,
				{ Position = UDim2.fromScale(x, 1.1), Rotation = math.random(-200, 200) },
				Enum.EasingStyle.Linear
			)
			fall.Completed:Once(function()
				c:Destroy()
			end)
		end
	end

	local function makeReel(count: number, prize: any)
		local reel = K.make("Frame", {
			Name = "Reel",
			Size = UDim2.fromScale(if count == 1 then 0.3 else 0.182, 1),
			ClipsDescendants = true,
			ZIndex = 5,
			Parent = reelHolder,
		})
		K.block(reel, Color3.fromRGB(20, 15, 50), 10, 3)
		local N, target = 26, 24
		local strip = K.make(
			"Frame",
			{ Name = "Strip", BackgroundTransparency = 1, Size = UDim2.fromScale(1, N / 3), ZIndex = 6, Parent = reel }
		)
		local won
		for i = 1, N do
			local p = if i == target then prize else o.prizes[math.random(#o.prizes)]
			local cell = K.make("ImageLabel", {
				Image = p.icon,
				BackgroundTransparency = 1,
				ScaleType = Enum.ScaleType.Fit,
				Position = UDim2.fromScale(0.08, (i - 1) / N),
				Size = UDim2.fromScale(0.84, 1 / N),
				ZIndex = 7,
				Parent = strip,
			})
			if i == target then
				won = cell
			end
		end
		-- cells are a third of the reel high: this puts `target` in the middle row
		return reel, strip, won, UDim2.fromScale(0, (2 - target) / 3)
	end

	function win.Skip()
		if busy then
			skip = true
		end
	end

	function win.Roll(forced: number?)
		if busy then
			return
		end
		busy, skip = true, false
		button.Text = "SKIP"
		for _, c in reelHolder:GetChildren() do
			if c:IsA("Frame") then
				c:Destroy()
			end
		end

		local tier, won
		if o.roll and not forced then
			tier, won = o.roll()
		else
			tier = o.tiers[forced or pickTier(o.tiers, math.random())]
			won = {}
			for i = 1, tier.count do
				won[i] = o.prizes[math.random(#o.prizes)]
			end
		end

		-- chest shakes harder, then bursts
		chest.Visible, chest.Rotation = true, 0
		head.Text, money.Text, rays.ImageTransparency = "...", "", 1
		for i = 1, 14 do
			if skip then
				break
			end
			chest.Rotation = (if i % 2 == 0 then 1 else -1) * i
			K.play("Tick", 1 + i / 20)
			pause(0.06)
		end
		K.flash(tier.color, 0.3)
		chest.Visible = false
		rays.ImageColor3, rays.ImageTransparency = tier.color, 0.35
		head.Text, head.TextColor3 = tier.name, tier.color
		K.punch(head, 1.4)
		rain(tier.count * 8)

		local reels = {}
		for i, p in won do
			local reel, strip, cell, goal = makeReel(#won, p)
			local sec = 1.4 + i * 0.55
			reels[i] = {
				reel = reel,
				cell = cell,
				strip = strip,
				goal = goal,
				sec = sec,
				tween = K.tween(strip, sec, { Position = goal }, Enum.EasingStyle.Quart),
			}
		end

		local total, spent = 0, 0
		for i, r in reels do
			pause(r.sec - spent)
			spent = r.sec
			r.tween:Cancel()
			r.strip.Position = r.goal
			local p = won[i]
			K.make("Frame", {
				BackgroundColor3 = p.color,
				BorderSizePixel = 0,
				Position = UDim2.fromScale(0.05, 0.33),
				Size = UDim2.fromScale(0.9, 0.34),
				ZIndex = 5,
				Parent = r.reel,
			}, { K.make("UICorner", { CornerRadius = UDim.new(0, 8) }) })
			K.punch(r.cell, 1.45)
			K.play("Reward", 1 + i * 0.08)
			total += p.cash or 0
			money.Text = "+" .. K.fmt(total)
			K.punch(money, 1.25)
		end

		if #won >= 3 then
			K.confetti(#won * 18)
			rain(#won * 10)
		end
		busy = false
		button.Text = "OPEN"
		if o.onDone then
			o.onDone(total, won)
		end
	end

	button.Activated:Connect(function()
		if busy then
			win.Skip()
		else
			win.Roll()
		end
	end)
	win.OnClose:Connect(win.Skip)

	return win
end
