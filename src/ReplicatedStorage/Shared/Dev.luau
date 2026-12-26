--!strict
-- Rules of the dev chat command without Roblox: who may use it, what the text says, which weapon or item a name is.
-- The server decides with these (DevService); the client only parses to send intent.
local Dev = {}

-- An owner id of 0 means "not set" and matches nobody.
function Dev.isOwner(userId: number, owner: number): boolean
	return owner ~= 0 and userId == owner
end

-- "Owner", "Tester" or nothing: what the name tag over a player's head says (owner, 2026-12-12). 0 matches nobody.
function Dev.role(userId: number, owner: number, testers: { number }): string?
	if Dev.isOwner(userId, owner) then
		return "Owner"
	end
	return if userId ~= 0 and table.find(testers, userId) then "Tester" else nil
end

-- The owner, or a tester the owner listed (owner, 2026-12-12): both may use the dev commands. 0 matches nobody.
function Dev.allowed(userId: number, owner: number, testers: { number }): boolean
	return userId ~= 0 and (Dev.isOwner(userId, owner) or table.find(testers, userId) ~= nil)
end

-- "/give Reach 8" -> "Reach", 8. The level is optional. Nothing (nil, nil) when the name is missing or the level is not
-- a whole number of at least 1.
function Dev.parse(text: string): (string?, number?)
	local words = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(words, word)
	end
	local name = words[2]
	if name == nil or #words > 3 then
		return nil, nil
	end
	if words[3] == nil then
		return name, nil
	end
	local level = tonumber(words[3])
	if level == nil or level < 1 or level % 1 ~= 0 then
		return nil, nil
	end
	return name, level
end

local PASS_WORDS = { vip = "VIP", crest = "SecondCrest" }

-- "/pass crest Some_One off" -> "SecondCrest", "Some_One", false. The name is "" for the caller. Nothing when the kind is
-- unknown or there are too many words.
function Dev.parsePass(text: string): (string?, string, boolean)
	local words = {}
	for word in string.gmatch(text, "%S+") do
		table.insert(words, word)
	end
	local on = true
	if #words > 2 and string.lower(words[#words]) == "off" then
		table.remove(words)
		on = false
	end
	local key = if words[2] then PASS_WORDS[string.lower(words[2])] else nil
	if key == nil or #words > 3 then
		return nil, "", on
	end
	return key, words[3] or "", on
end

-- Case-insensitive: "weapon" or "item" and the real id, or nothing. The name players see (Title, spaces left out) works
-- too.
function Dev.find(name: string, weapons: { [string]: any }, items: { [string]: any }): (string?, string?)
	local lower = string.lower(name)
	local function matches(id: string, def: any): boolean
		local title = type(def) == "table" and def.Title
		return string.lower(id) == lower
			or (type(title) == "string" and string.lower((string.gsub(title, "%s", ""))) == lower)
	end
	for id, def in weapons do
		if matches(id, def) then
			return "weapon", id
		end
	end
	for id, def in items do
		if matches(id, def) then
			return "item", id
		end
	end
	return nil, nil
end

return Dev
