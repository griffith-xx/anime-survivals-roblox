--!strict

-- Weapon evolution rules, no Roblox. A recipe of kind A merges two weapons that are both at their maximum into one new
-- weapon; kind B turns one weapon at its maximum into a new one while the player holds an item. Pure: it works on the
-- loadout tables of Loadout.luau, but does not require that module (Shared modules do not require one another).

export type Entry = { id: string, level: number }
export type Loadout = { weapons: { Entry }, items: { Entry } }
-- One number for every id, or a function from id to its own maximum.
export type MaxLevel = number | (id: string) -> number
-- A has Weapons (two ids); B has Weapon and Item. To is the id of the evolved weapon.
export type Recipe = { To: string, Weapons: { string }?, Weapon: string?, Item: string? }

local function capOf(max: MaxLevel, id: string): number
	return if type(max) == "number" then max else max(id)
end

local function find(list: { Entry }, id: string): number?
	for i, e in list do
		if e.id == id then
			return i
		end
	end
	return nil
end

-- The weapons a recipe takes away.
local function sources(recipe: Recipe): { string }
	return recipe.Weapons or { recipe.Weapon :: string }
end

local function met(l: Loadout, recipe: Recipe, maxLevel: MaxLevel): boolean
	for _, id in sources(recipe) do
		local at = find(l.weapons, id)
		if at == nil or l.weapons[at].level < capOf(maxLevel, id) then
			return false
		end
	end
	if recipe.Item then
		local at = find(l.items, recipe.Item)
		return at ~= nil and l.items[at].level >= 1
	end
	return true
end

local Evolution = {}

-- The first recipe the loadout meets, or nil. A recipe is skipped when the player already holds its To weapon.
function Evolution.ready(l: Loadout, recipes: { Recipe }, maxLevel: MaxLevel): Recipe?
	for _, recipe in recipes do
		if find(l.weapons, recipe.To) == nil and met(l, recipe, maxLevel) then
			return recipe
		end
	end
	return nil
end

-- The weapons of every recipe whose To weapon is held: they are never offered again, whether the player evolved into
-- To or started with it, as if still held at their maximum.
function Evolution.usedUp(l: Loadout, recipes: { Recipe }): { string }
	local out: { string } = {}
	for _, recipe in recipes do
		if find(l.weapons, recipe.To) ~= nil then
			for _, id in sources(recipe) do
				table.insert(out, id)
			end
		end
	end
	return out
end

-- What a player reads about the recipes a weapon or an item is part of, or nil. `title` turns an id into its shown name.
function Evolution.hint(id: string, recipes: { Recipe }, title: (id: string) -> string): string?
	local lines: { string } = {}
	for _, recipe in recipes do
		local into = title(recipe.To)
		if recipe.Item == id then
			table.insert(lines, `With this, a chest turns a max level {title(recipe.Weapon :: string)} into {into}.`)
		elseif recipe.Weapon == id then
			table.insert(lines, `At max level with {title(recipe.Item :: string)}, a chest turns it into {into}.`)
		elseif recipe.Weapons and table.find(recipe.Weapons, id) then
			local other = if recipe.Weapons[1] == id then recipe.Weapons[2] else recipe.Weapons[1]
			table.insert(lines, `At max level with a max level {title(other)}, a chest merges them into {into}.`)
		end
	end
	return if #lines > 0 then table.concat(lines, "\n") else nil
end

-- Takes the recipe's weapons away and puts the new one, at level 1, where the first of them stood. Changes nothing and
-- returns false when a weapon of the recipe is not held.
function Evolution.apply(l: Loadout, recipe: Recipe): boolean
	local ids = sources(recipe)
	local firstAt = math.huge
	for _, id in ids do
		local at = find(l.weapons, id)
		if at == nil then
			return false
		end
		firstAt = math.min(firstAt, at)
	end
	for _, id in ids do
		table.remove(l.weapons, find(l.weapons, id) :: number)
	end
	table.insert(l.weapons, firstAt, { id = recipe.To, level = 1 })
	return true
end

return Evolution
