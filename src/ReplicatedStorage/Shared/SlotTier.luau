--!strict
-- What the colour of a weapon or item frame says (owner, 2026-12-14): how far it is levelled.
--   "low" levels 1-2 · "high" level 3 and up · "max" the top level · "evolved" the result of an evolution
return function(id: string, level: number, max: number, recipes: { { To: string } }): string
	for _, recipe in recipes do
		if recipe.To == id then
			return "evolved"
		end
	end
	if level >= max then
		return "max"
	end
	return if level >= 3 then "high" else "low"
end
