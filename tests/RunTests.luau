-- Corre todos los tests de ServerStorage.Tests con Jest-Lua.
-- Uso desde Studio (barra de comandos o MCP execute_luau, modo Edit):
--   return require(game.ServerStorage.Tests.RunTests:Clone())()
-- Devuelve { success, passed, failed, total, failedSuites }; el detalle sale en la consola (Output).
-- failedSuites cuenta los archivos .spec que ni siquiera cargaron (por ejemplo, un require roto): sus tests no
-- aparecen en failed, así que hay que mirar los dos.
-- Requiere el flag FFlagEnableLoadModule (ver README).

local ServerStorage = game:GetService("ServerStorage")

return function()
	local Jest = require(ServerStorage.DevPackages.Jest)
	local status, output = Jest.runCLI(
		ServerStorage.Tests,
		{ verbose = false, ci = false },
		{ ServerStorage.Tests }
	)
		:awaitStatus()

	if status ~= "Resolved" then
		error(`Jest no pudo correr: {output}`)
	end

	local results = output.results
	return {
		success = results.success,
		passed = results.numPassedTests,
		failed = results.numFailedTests,
		total = results.numTotalTests,
		failedSuites = results.numFailedTestSuites,
	}
end
