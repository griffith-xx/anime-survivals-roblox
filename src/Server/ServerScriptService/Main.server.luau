local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

Owl.AddServices(script.Parent.Services)

Owl.Start({
	GlobalMiddleware = {
		Inbound = {
			Owl.Util.RateLimiter.perPlayer(30, 1, "Global"),
		},
	},
})
	:andThen(function()
		print("Owl Server started!")
	end)
	:catch(warn)
