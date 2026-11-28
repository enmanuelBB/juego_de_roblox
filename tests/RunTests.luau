-- Corre todos los tests de ServerStorage.Tests con Jest-Lua.
-- Uso desde Studio (barra de comandos o MCP execute_luau, modo Edit):
--   return require(game.ServerStorage.Tests.RunTests)()
-- Requiere el flag FFlagEnableLoadModule (ver README).

local ServerStorage = game:GetService("ServerStorage")

return function()
	local Jest = require(ServerStorage.DevPackages.Jest)
	local result = Jest.runCLI(ServerStorage.Tests, { verbose = true, ci = false }, { ServerStorage.Tests })
		:awaitStatus()
	return result
end
