local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TextChatService = game:GetService("TextChatService")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local ChestWindow = require(ReplicatedStorage.Shared.ChestWindow)
local Config = require(ReplicatedStorage.Shared.Config)
local K = require(ReplicatedStorage.Shared.KitUI)

-- Chat command /chestdemo [1-6] [evo]: shows the treasure chest screen with made-up results, in the lobby and in a run, to
-- test its look and sounds. Client only: nothing is rolled, granted or sent to the server. "/chestdemo 5 evo" is five
-- results with an evolution first; no number means 3.
local ChestDemoController = Owl.CreateController({
	Name = "ChestDemoController",
})

local LID_SECONDS = 0.9 -- the lid sound plays first, as in a run

local function results(count: number, evo: boolean)
	local evolved = {} -- evolved weapons have no levels, so they are never an upgrade
	for _, recipe in Config.Evolutions do
		evolved[recipe.To] = true
	end
	local ids = {}
	for id, def in Config.Weapons do
		if def.Icon and not evolved[id] then
			table.insert(ids, { def = def })
		end
	end
	for _, def in Config.Items do
		if def.Icon then
			table.insert(ids, { def = def })
		end
	end
	local list = {}
	if evo then
		local recipe = Config.Evolutions[1]
		local from = {}
		for _, id in recipe.Weapons or { recipe.Weapon } do
			table.insert(from, Config.Weapons[id].Name)
		end
		if recipe.Item then
			table.insert(from, Config.Items[recipe.Item].Name)
		end
		local to = Config.Weapons[recipe.To]
		table.insert(list, { icon = to.Icon, name = to.Name, sub = table.concat(from, " + "), evolved = true })
	end
	while #list < count and #ids > 0 do
		local def = table.remove(ids, math.random(#ids)).def
		local level = math.random(2, 5)
		table.insert(list, {
			icon = def.Icon,
			name = def.Title or def.Name,
			sub = `Lv {level - 1} → {level}`,
			level = level,
			max = Config.maxLevel(def.Name),
		})
	end
	return list
end

function ChestDemoController:OwlStart()
	local pool = {}
	for _, defs in { Config.Weapons, Config.Items } do
		for _, def in defs do
			if def.Icon then
				table.insert(pool, def.Icon)
			end
		end
	end
	local window = ChestWindow(K.screen("ChestDemo", 20), pool)
	local run = 0 -- a new demo or a close drops the auto-close of the one before

	local function close()
		run += 1
		window.Hide()
	end

	local command = Instance.new("TextChatCommand")
	command.Name = "ChestDemo"
	command.PrimaryAlias = "/chestdemo"
	command.Triggered:Connect(function(_, text: string)
		local count, evo = 3, false
		for word in string.gmatch(text, "%S+") do
			if string.lower(word) == "evo" then
				evo = true
			elseif tonumber(word) and tonumber(word) % 1 == 0 then
				count = math.clamp(tonumber(word) :: number, 1, 6)
			end
		end
		local prizes = results(count, evo)
		close()
		local me = run
		window.Lid()
		task.delay(LID_SECONDS, function()
			if run ~= me then
				return
			end
			window.Show(prizes, true, close)
			task.delay(Config.Chest.Seconds + 3, function()
				if run == me then
					close()
				end
			end)
		end)
	end)
	command.Parent = TextChatService
end

return ChestDemoController
