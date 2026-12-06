local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

Owl.AddControllers(script.Parent.Controllers)

Owl.Start()
	:andThen(function()
		print("Owl Client started!")
	end)
	:catch(warn)
