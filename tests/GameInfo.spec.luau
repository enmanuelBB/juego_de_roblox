local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ServerStorage = game:GetService("ServerStorage")

local JestGlobals = require(ServerStorage.DevPackages.JestGlobals)
local describe, it, expect = JestGlobals.describe, JestGlobals.it, JestGlobals.expect

local GameInfo = require(ReplicatedStorage.Shared.GameInfo)

describe("GameInfo", function()
	it("tiene nombre y versión", function()
		expect(GameInfo.Name).toBe("The Last Gate")
		expect(GameInfo.Version).toMatch("^%d+%.%d+%.%d+$")
	end)
end)
