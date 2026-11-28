# Activa FFlagEnableLoadModule en Roblox Studio (lo necesita Jest-Lua para correr tests).
# Cada actualizacion de Studio crea una carpeta de version nueva y se pierde: volver a correrlo.
# Uso: powershell -ExecutionPolicy Bypass -File scripts/habilitar-tests.ps1   (y reiniciar Studio)

$versions = Join-Path $env:LOCALAPPDATA "Roblox\Versions"
$studio = Get-ChildItem $versions -Directory |
	Where-Object { Test-Path (Join-Path $_.FullName "RobloxStudioBeta.exe") } |
	Sort-Object LastWriteTime -Descending |
	Select-Object -First 1

if (-not $studio) { Write-Error "No se encontro Roblox Studio en $versions"; exit 1 }

$dir = Join-Path $studio.FullName "ClientSettings"
New-Item -ItemType Directory -Force $dir | Out-Null
$file = Join-Path $dir "ClientAppSettings.json"

$settings = @{}
if (Test-Path $file) {
	(Get-Content $file -Raw | ConvertFrom-Json).PSObject.Properties | ForEach-Object { $settings[$_.Name] = $_.Value }
}
$settings["FFlagEnableLoadModule"] = $true
$settings | ConvertTo-Json | Set-Content $file -Encoding ascii

Write-Host "Listo: $file"
Write-Host "Reinicia Roblox Studio para que tome el cambio."
