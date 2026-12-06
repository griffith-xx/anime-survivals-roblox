---
title: "Three-Service Dependency Chain"
section: examples
source: "https://owlknit-docs.vercel.app/examples/dependency-chain"
description: "Server only. Three Services with a real dependency graph, and the OwlInit order Owl guarantees from it. See core-concepts/dependencies and lifecycle."
---
## Three-Service Dependency Chain

DataService, InventoryService, and ShopService: a real dependency graph and the OwlInit order it guarantees.

Topics: Dependencies, OwlInit, topological sort. Note: use `Owl.GetService(name)`; the Service method form is `self:GetService(name)` (colon), and `self.GetService(name)` with a dot passes the wrong arguments.

ServerScriptService/Services/DataService.lua

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local DataService = Owl.CreateService({
    Name = "DataService",
    Dependencies = {},
})

function DataService:OwlInit()
    print("[DataService] Ready.")
end

function DataService:OwlStart()
end

return DataService
```

ServerScriptService/Services/InventoryService.lua

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local InventoryService = Owl.CreateService({
    Name = "InventoryService",
    Dependencies = { "DataService" },
})

function InventoryService:OwlInit()
    self.DataService = Owl.GetService("DataService")
    print("[InventoryService] Ready, DataService was already initialized.")
end

function InventoryService:OwlStart()
end

return InventoryService
```

ServerScriptService/Services/ShopService.lua

```lua
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Owl = require(ReplicatedStorage.OwlKnit.Owl)

local ShopService = Owl.CreateService({
    Name = "ShopService",
    Dependencies = { "DataService", "InventoryService" },
})

function ShopService:OwlInit()
    self.DataService = Owl.GetService("DataService")
    self.InventoryService = Owl.GetService("InventoryService")
    print("[ShopService] Ready, both dependencies were already initialized.")
end

function ShopService:OwlStart()
end

return ShopService
```

What's happening here

- Owl computes a topological sort from these three Dependencies tables: the OwlInit order is always DataService, then InventoryService, then ShopService.
- Even though ShopService lists two dependencies, Owl guarantees only that this Service's own dependencies finished first, not any order among unrelated Services.
- Removing "DataService" from ShopService.Dependencies while still calling Owl.GetService("DataService") in OwlInit may work by luck, then fail intermittently once load order changes. Declaring Dependencies is what prevents that.
