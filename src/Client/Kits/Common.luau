--!strict
-- Lo que comparten los kits del cliente (fase 5). Cada kit tiene Start, Stop, OnPressed(action), OnReleased(action)
-- y Step(dt); Combat elige cuál según el atributo Personaje que publica el servidor.

local Players = game:GetService("Players")

local Common = {}

local player = Players.LocalPlayer

export type ClientKit = {
	Start: () -> (),
	Stop: () -> (),
	OnPressed: (action: string) -> (),
	OnReleased: (action: string) -> (),
	Step: (dt: number) -> (),
}

-- De pie y con la partida en curso (el servidor lo vuelve a mirar).
function Common.CanAct(): boolean
	return player:GetAttribute("Caido") ~= true
end

-- La habilidad está aprendida y fuera de enfriamiento (según lo último que publicó el servidor).
function Common.Ready(slot: number): boolean
	local rank = (player:GetAttribute(`Rango{slot}`) :: number?) or 0
	local readyAt = (player:GetAttribute(`ListoEn{slot}`) :: number?) or 0
	return rank >= 1 and workspace:GetServerTimeNow() >= readyAt
end

return Common
