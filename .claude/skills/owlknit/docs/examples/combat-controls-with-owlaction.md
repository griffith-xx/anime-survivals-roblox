---
title: "Combat Controls with OwlAction"
section: examples
source: "https://owlknit-docs.vercel.app/examples/combat-input"
description: "Client only. A priority-based ActionMap (Owl.Util.Action) that handles attack, block and dodge on keyboard and gamepad, and is disabled when a menu opens."
---
## Combat Controls with OwlAction

A priority-based ActionMap driving attack/block/dodge, cleanly swapped out for a menu control scheme.

Topics: OwlAction, ActionMap, ContextActionService

StarterPlayerScripts/Controllers/CombatController.lua

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)
local OwlAction = Owl.Util.Action

local CombatController = Owl.CreateController({ Name = "CombatController" })

function CombatController:OwlInit()
    self.CombatMap = OwlAction.CreateActionMap({
        Name = "Combat",
        Actions = {
            Attack = { Enum.UserInputType.MouseButton1 },
            Block  = { Enum.KeyCode.F },
            Dodge  = { Enum.KeyCode.LeftShift, Enum.KeyCode.ButtonR2 },
        },
        Priority = Enum.ContextActionPriority.High.Value,
    })
end

function CombatController:OwlStart()
    self.CombatMap:Bind("Attack", function(state)
        if state == "Begin" then self:PerformAttack() end
    end)

    self.CombatMap:Bind("Dodge", function(state)
        if state == "Begin" then self:PerformDodge() end
    end)

    self.CombatMap:Enable()
end

function CombatController:EnterMenu()
    self.CombatMap:Disable() -- > // frees the keys for a Menu ActionMap
end

return CombatController
```

What's happening here

- Dodge lists two inputs (LeftShift and ButtonR2). Either triggers the same action, so one Bind covers keyboard and gamepad.
- Nothing is bound to ContextActionService until :Enable() runs; creating the ActionMap alone has no effect on input.
- :Disable() releases every input this map claimed, so a Menu ActionMap can take over without manual UnbindAction calls.
- Bound callbacks run in their own thread (task.spawn). An action with no callback bound is passed through (Pass); one with a callback is consumed (Sink).
