local Lighting = game:GetService("Lighting")

-- Sets the light of a map or of the lobby from its data: `Properties` are properties of Lighting, `Effects` maps a class
-- name to the properties of the one effect of that class. The effects of the place (a default Atmosphere, say) are
-- reused, not duplicated. A bad property name stops the server at start, which is the point.
local MapLight = {}

function MapLight.apply(cfg)
	for prop, value in cfg.Properties do
		(Lighting :: any)[prop] = value
	end
	for className, props in cfg.Effects do
		local effect: any = Lighting:FindFirstChildOfClass(className) or Instance.new(className)
		for prop, value in props do
			effect[prop] = value
		end
		effect.Parent = Lighting
	end
end

return MapLight
