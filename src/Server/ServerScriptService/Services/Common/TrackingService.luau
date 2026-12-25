local AnalyticsService = game:GetService("AnalyticsService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local RunMilestones = require(ReplicatedStorage.Shared.RunMilestones)

-- Module level: player hooks run before OwlInit (MISTAKE.md 3).
local counted: { [Player]: number } = {} -- milestones already sent

-- Every analytics event of the game (owner, 2026-12-14). Only what Roblox's dashboards do not already show (they have
-- sessions, play time and D1/D7 retention): how far a new player gets, and how each run starts and ends. Roblox does
-- not record events from Studio; the printed lines show what would be sent.
--
-- Onboarding funnel, once per player ever: 1 joined, 2 started a run, then one step per Shared/RunMilestones. A later
-- step fills in the ones before it, so every step must be impossible to reach without them.
local TrackingService = Owl.CreateService({
	Name = "TrackingService",
})

local function send(line: string, call: () -> ())
	print(`[TrackingService] {line}`)
	local ok, err = pcall(call)
	if not ok then
		warn(`[TrackingService] {line} failed: {tostring(err)}`)
	end
end

local function step(plr: Player, number: number, name: string)
	send(`user={plr.UserId} step {number} {name}`, function()
		AnalyticsService:LogOnboardingFunnelStepEvent(plr, number, name)
	end)
end

local function custom(plr: Player, name: string, value: number, fields: { string })
	send(`user={plr.UserId} {name} value={value} {table.concat(fields, " ")}`, function()
		local keyed = {}
		for i, field in fields do
			keyed[Enum.AnalyticsCustomFieldKeys["CustomField0" .. i].Name] = field
		end
		AnalyticsService:LogCustomEvent(plr, name, value, keyed)
	end)
end

function TrackingService:OwlOnPlayerAdded(plr: Player)
	step(plr, 1, "Joined")
end

function TrackingService:OwlOnPlayerRemoving(plr: Player)
	counted[plr] = nil
end

function TrackingService:RunStarted(plr: Player, map: string, party: number)
	step(plr, 2, "Started a run")
	custom(plr, "RunStarted", 1, { `map={map}`, `party={party}` })
end

-- Called while the run goes on; each milestone is sent once.
function TrackingService:RunReached(plr: Player, seconds: number)
	local before = counted[plr] or 0
	local after = RunMilestones.passed(before, seconds)
	counted[plr] = after
	for i = before + 1, after do
		step(plr, i + 2, `Reached {RunMilestones.Seconds[i] // 60}:00`)
	end
end

-- A paid revive was offered, to see how many offers are taken (Roblox charts the purchases).
function TrackingService:ReviveOffered(plr: Player, seconds: number)
	custom(plr, "ReviveOffered", math.floor(seconds), {})
end

-- reason: "won", "wiped", "lobby button" or "disconnected". The value is the seconds played, for the spread of run
-- lengths.
function TrackingService:RunEnded(plr: Player, reason: string, seconds: number, map: string, party: number)
	custom(plr, "RunEnded", math.floor(seconds), { `reason={reason}`, `map={map}`, `party={party}` })
end

return TrackingService
