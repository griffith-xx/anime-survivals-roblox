--!strict
-- Which half of the one place this server is: "Run" or "Lobby", also the folder each Main loads.
local Mode = {}

-- studioChoice is passed only in Studio, where PrivateServerId is empty in Test mode.
function Mode.of(privateServerId: string, privateServerOwnerId: number, studioChoice: unknown): string
	if studioChoice == "Run" or studioChoice == "Lobby" then
		return studioChoice :: string
	end
	-- A reserved server has an id but no owner; a VIP server has an owner and is a lobby.
	if privateServerId ~= "" and privateServerOwnerId == 0 then
		return "Run"
	end
	return "Lobby"
end

return Mode
