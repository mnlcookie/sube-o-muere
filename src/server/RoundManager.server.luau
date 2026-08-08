-- RoundManager.server.luau
-- Maneja el ciclo completo: ronda -> corte de altura -> fin -> reinicio automático

local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)
local TowerGeneratorModule = require(ReplicatedStorage.Shared.TowerGeneratorModule)

-- ===== TESTING =====
local CUT_INTERVAL = 10
local ROUND_START_DELAY = 3
local TESTING_MODE = true
local MAX_ROUND_TIME_TESTING = 20
-- ===== PRODUCTION (usar estos valores para el juego real) =====
-- local CUT_INTERVAL = 10
-- local ROUND_START_DELAY = 5
-- local TESTING_MODE = false

local ROUND_END_DELAY = 5

local eliminatedPlayers = {}
local roundActive = false

local function getPlayerHeight(player)
	local character = player.Character
	if not character then return nil end

	local rootPart = character:FindFirstChild("HumanoidRootPart")
	if not rootPart then return nil end

	return rootPart.Position.Y
end

local function countAlivePlayers()
	local count = 0
	for _, player in ipairs(Players:GetPlayers()) do
		if not eliminatedPlayers[player.UserId] then
			count = count + 1
		end
	end
	return count
end

local function eliminatePlayer(player)
	if eliminatedPlayers[player.UserId] then return end
	eliminatedPlayers[player.UserId] = true

	print("[RoundManager] Eliminado:", player.Name)

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 0
			humanoid.JumpPower = 0
			humanoid.PlatformStand = true
		end
	end

	RemoteEvents.EnterSpectatorMode:FireClient(player)
end

local function updateHud(timeRemaining, statusText)
	for _, player in ipairs(Players:GetPlayers()) do
		local height = getPlayerHeight(player) or 0
		local alive = countAlivePlayers()

		RemoteEvents.HudUpdate:FireClient(player, {
			timeRemaining = timeRemaining,
			height = math.floor(height),
			playersAlive = alive,
			eliminated = eliminatedPlayers[player.UserId] or false,
			statusText = statusText,
		})
	end
end

local function performHeightCut()
	print("[RoundManager] Ejecutando corte de altura...")

	local alivePlayers = {}

	for _, player in ipairs(Players:GetPlayers()) do
		if not eliminatedPlayers[player.UserId] then
			local height = getPlayerHeight(player)
			if height then
				table.insert(alivePlayers, {player = player, height = height})
			end
		end
	end

	-- TESTING: "< 1" permite forzar corte con 1 solo jugador.
	-- PRODUCTION: cambiar a "<= 1" para no eliminar cuando solo queda 1 jugador.
	if #alivePlayers < 1 then
		print("[RoundManager] Muy pocos jugadores vivos, no se hace corte.")
		return
	end

	table.sort(alivePlayers, function(a, b)
		return a.height < b.height
	end)

	local cutAmount = math.floor(#alivePlayers / 3)
	if cutAmount < 1 then cutAmount = 1 end

	print("[RoundManager] Jugadores vivos:", #alivePlayers, "| Se eliminan:", cutAmount)

	for i = 1, cutAmount do
		eliminatePlayer(alivePlayers[i].player)
	end
end

-- Reinicia a un jugador: lo revive, lo regresa al spawn, resetea su estado.
-- Queda congelado (WalkSpeed 0) hasta que arranque la siguiente cuenta regresiva.
local function resetPlayer(player)
	eliminatedPlayers[player.UserId] = nil

	local character = player.Character
	if character then
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if humanoid then
			humanoid.WalkSpeed = 0
			humanoid.JumpPower = 0
			humanoid.PlatformStand = false
			humanoid.Health = humanoid.MaxHealth
		end

		local spawnLocation = Workspace:FindFirstChild("SpawnLocation")
		if spawnLocation then
			character:PivotTo(spawnLocation.CFrame + Vector3.new(0, 5, 0))
		end
	end

	RemoteEvents.ExitSpectatorMode:FireClient(player)
end

local function resetAllPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		resetPlayer(player)
	end
end

-- Congela a todos los jugadores (usado durante la cuenta regresiva inicial,
-- para que nadie pueda moverse ni saltar antes de que arranque la ronda)
local function freezeAllPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		local character = player.Character
		if character then
			local humanoid = character:FindFirstChildOfClass("Humanoid")
			if humanoid then
				humanoid.WalkSpeed = 0
				humanoid.JumpPower = 0
			end
		end
	end
end

-- Libera a todos los jugadores vivos (usado justo cuando arranca la ronda)
local function unfreezeAllPlayers()
	for _, player in ipairs(Players:GetPlayers()) do
		if not eliminatedPlayers[player.UserId] then
			local character = player.Character
			if character then
				local humanoid = character:FindFirstChildOfClass("Humanoid")
				if humanoid then
					humanoid.WalkSpeed = 20
					humanoid.JumpPower = 60
				end
			end
		end
	end
end

-- Loop de una sola ronda: cuenta regresiva + cortes hasta que termine
local function runSingleRound()
	roundActive = true
	print("[RoundManager] ¡Ronda iniciada!")

	local totalRoundTime = 0

	while roundActive do
		local timeUntilCut = CUT_INTERVAL

		while timeUntilCut > 0 do
			updateHud(timeUntilCut, "playing")
			task.wait(1)
			timeUntilCut = timeUntilCut - 1
			totalRoundTime = totalRoundTime + 1
		end

		if not TESTING_MODE and countAlivePlayers() <= 1 then
			print("[RoundManager] Solo queda 1 jugador o menos, terminando ronda.")
			roundActive = false
			break
		end

		if TESTING_MODE and totalRoundTime >= MAX_ROUND_TIME_TESTING then
			print("[RoundManager] [TESTING] Tiempo máximo alcanzado, forzando fin de ronda.")
			roundActive = false
			break
		end

		performHeightCut()
	end

	print("[RoundManager] Ronda terminada.")
end

-- Loop principal: ronda -> espera -> reinicio -> ronda de nuevo, para siempre
local function mainLoop()
	while true do
		print("[RoundManager] La ronda empieza en", ROUND_START_DELAY, "segundos...")

		-- Nadie puede moverse mientras cuenta la espera inicial
		freezeAllPlayers()

		local countdown = ROUND_START_DELAY
		while countdown > 0 do
			freezeAllPlayers() -- re-aplica por si alguien se conectó a mitad de la espera
			updateHud(countdown, "starting")
			task.wait(1)
			countdown = countdown - 1
		end

		-- ¡Ya pueden moverse! Arranca la ronda de verdad
		unfreezeAllPlayers()

		runSingleRound()

		print("[RoundManager] Reiniciando en", ROUND_END_DELAY, "segundos...")

		local endCountdown = ROUND_END_DELAY
		while endCountdown > 0 do
			updateHud(endCountdown, "ended")
			task.wait(1)
			endCountdown = endCountdown - 1
		end

		TowerGeneratorModule.generateTower()
		resetAllPlayers()

		print("[RoundManager] Todo reiniciado, empezando nueva ronda.")
	end
end

mainLoop()