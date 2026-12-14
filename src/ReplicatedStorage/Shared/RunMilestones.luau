--!strict
-- The points of a run a new player is measured against, in seconds (TrackingService).
local RunMilestones = {
	Seconds = { 120, 300, 600, 1200, 1800 },
}

-- How many milestones a run of this length has passed, never fewer than already counted.
function RunMilestones.passed(counted: number, seconds: number): number
	while RunMilestones.Seconds[counted + 1] and seconds >= RunMilestones.Seconds[counted + 1] do
		counted += 1
	end
	return counted
end

return RunMilestones
