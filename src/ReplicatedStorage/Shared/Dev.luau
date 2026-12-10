--!strict
-- Rules of the dev chat command without Roblox: who may use it, what the text says, which weapon or item a name is.
-- The server decides with these (DevService); the client only parses to send intent.
local Dev = {}

-- An owner id of 0 means "not set" and matches nobody.
function Dev.isOwner(userId: number, owner: number): boolean
	return owner ~= 0 and userId == owner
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

-- Case-insensitive: "weapon" or "item" and the real id, or nothing.
function Dev.find(name: string, weapons: { [string]: any }, items: { [string]: any }): (string?, string?)
	local lower = string.lower(name)
	for id in weapons do
		if string.lower(id) == lower then
			return "weapon", id
		end
	end
	for id in items do
		if string.lower(id) == lower then
			return "item", id
		end
	end
	return nil, nil
end

return Dev
