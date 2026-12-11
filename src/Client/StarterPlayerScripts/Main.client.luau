local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

-- The server decides the mode; it may not have set it yet when this client starts.
while ReplicatedStorage:GetAttribute("Mode") == nil do
	ReplicatedStorage:GetAttributeChangedSignal("Mode"):Wait()
end

Owl.AddControllers(script.Parent.Controllers:FindFirstChild(ReplicatedStorage:GetAttribute("Mode")))
Owl.AddControllers(script.Parent.Controllers.Common) -- both modes

Owl.Start()
	:andThen(function()
		print("Owl Client started!")
	end)
	:catch(warn)
