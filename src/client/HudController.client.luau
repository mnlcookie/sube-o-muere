-- HudController.client.luau
-- Muestra el HUD con tiempo restante, altura y jugadores vivos

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local GuiService = game:GetService("GuiService")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)
local hudUpdateEvent = RemoteEvents.HudUpdate

local screenGui = Instance.new("ScreenGui")
screenGui.Name = "GameHud"
screenGui.ResetOnSpawn = false
screenGui.IgnoreGuiInset = true -- cubre TODA la pantalla (elimina el hueco de arriba)
screenGui.Parent = playerGui

local mainFrame = Instance.new("Frame")
mainFrame.Size = UDim2.new(0, 220, 0, 90)
-- 20 px de margen + el alto del inset de Roblox, para que no quede bajo el menú
mainFrame.Position = UDim2.new(0, 20, 0, 90 + GuiService:GetGuiInset().Y)
mainFrame.BackgroundColor3 = Color3.fromRGB(20, 20, 30)
mainFrame.BackgroundTransparency = 0.3
mainFrame.BorderSizePixel = 0
mainFrame.Parent = screenGui

local corner = Instance.new("UICorner")
corner.CornerRadius = UDim.new(0, 10)
corner.Parent = mainFrame

local timeLabel = Instance.new("TextLabel")
timeLabel.Size = UDim2.new(1, 0, 0, 30)
timeLabel.Position = UDim2.new(0, 0, 0, 5)
timeLabel.BackgroundTransparency = 1
timeLabel.Text = "⏱️ 60s"
timeLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
timeLabel.TextScaled = true
timeLabel.Font = Enum.Font.GothamBold
timeLabel.Parent = mainFrame

local heightLabel = Instance.new("TextLabel")
heightLabel.Size = UDim2.new(1, 0, 0, 25)
heightLabel.Position = UDim2.new(0, 0, 0, 35)
heightLabel.BackgroundTransparency = 1
heightLabel.Text = "📏 Altura: 0m"
heightLabel.TextColor3 = Color3.fromRGB(200, 255, 200)
heightLabel.TextScaled = true
heightLabel.Font = Enum.Font.Gotham
heightLabel.Parent = mainFrame

local aliveLabel = Instance.new("TextLabel")
aliveLabel.Size = UDim2.new(1, 0, 0, 25)
aliveLabel.Position = UDim2.new(0, 0, 0, 62)
aliveLabel.BackgroundTransparency = 1
aliveLabel.Text = "👥 Vivos: 1"
aliveLabel.TextColor3 = Color3.fromRGB(255, 220, 150)
aliveLabel.TextScaled = true
aliveLabel.Font = Enum.Font.Gotham
aliveLabel.Parent = mainFrame

-- Viñeta roja en los bordes (efecto de eliminado, permanece mientras estés eliminado)
local vignetteFolder = Instance.new("Folder")
vignetteFolder.Name = "RedVignette"
vignetteFolder.Parent = screenGui

local EDGE_THICKNESS = 150

local function createEdgeGlow(anchorPoint, position, size, rotation)
	local edge = Instance.new("Frame")
	edge.AnchorPoint = anchorPoint
	edge.Position = position
	edge.Size = size
	edge.BackgroundColor3 = Color3.fromRGB(255, 0, 0)
	edge.BackgroundTransparency = 1
	edge.BorderSizePixel = 0
	edge.ZIndex = 1
	edge.Parent = vignetteFolder

	local gradient = Instance.new("UIGradient")
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.4),
		NumberSequenceKeypoint.new(0.2, 0.6),
		NumberSequenceKeypoint.new(0.45, 0.85),
		NumberSequenceKeypoint.new(0.7, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	gradient.Rotation = rotation
	gradient.Parent = edge

	return edge
end

-- Solo 4 barras: la superior ocupa todo el ancho y la lateral toda la altura,
-- así en las esquinas se solapan solas y el rojo queda continuo (sin cuadrados).
local edgeTop = createEdgeGlow(Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(1, 0, 0, EDGE_THICKNESS), 90)
local edgeBottom = createEdgeGlow(Vector2.new(0, 1), UDim2.new(0, 0, 1, 0), UDim2.new(1, 0, 0, EDGE_THICKNESS), 270)
local edgeLeft = createEdgeGlow(Vector2.new(0, 0), UDim2.new(0, 0, 0, 0), UDim2.new(0, EDGE_THICKNESS, 1, 0), 0)
local edgeRight = createEdgeGlow(Vector2.new(1, 0), UDim2.new(1, 0, 0, 0), UDim2.new(0, EDGE_THICKNESS, 1, 0), 180)

local vignetteEdges = {edgeTop, edgeBottom, edgeLeft, edgeRight}

-- Mensaje grande centrado de "ELIMINADO" (este sí desaparece después de unos segundos)
local eliminatedLabel = Instance.new("TextLabel")
eliminatedLabel.Name = "EliminatedLabel"
eliminatedLabel.AnchorPoint = Vector2.new(0.5, 0.5)
eliminatedLabel.Size = UDim2.new(0, 500, 0, 100)
eliminatedLabel.Position = UDim2.new(0.5, 0, 0.4, 0)
eliminatedLabel.BackgroundTransparency = 1
eliminatedLabel.Text = "❌ ELIMINADO"
eliminatedLabel.TextColor3 = Color3.fromRGB(255, 60, 60)
eliminatedLabel.TextStrokeTransparency = 0.5
eliminatedLabel.TextStrokeColor3 = Color3.fromRGB(0, 0, 0)
eliminatedLabel.TextScaled = true
eliminatedLabel.Font = Enum.Font.GothamBlack
eliminatedLabel.TextTransparency = 1
eliminatedLabel.Visible = false
eliminatedLabel.Parent = screenGui

-- =====================================================
-- Control centralizado de la viñeta (mostrar / ocultar)
-- =====================================================
local vignetteVisible = false
local pulseActive = false

local function fadeVignette(targetTransparency, duration)
	for _, edge in ipairs(vignetteEdges) do
		TweenService:Create(
			edge,
			TweenInfo.new(duration, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
			{BackgroundTransparency = targetTransparency}
		):Play()
	end
end

-- Pulso suave mientras estás eliminado.
-- Si no lo quieres, borra startPulse/stopPulse y la línea startPulse() de abajo.
local function startPulse()
	if pulseActive then return end
	pulseActive = true
	task.spawn(function()
		while pulseActive do
			task.wait(1.2)
			if not pulseActive then break end
			fadeVignette(0.35, 1.2)
			task.wait(1.2)
			if not pulseActive then break end
			fadeVignette(0, 1.2)
		end
	end)
end

local function stopPulse()
	pulseActive = false
end

local hasShownEliminated = false

local function showEliminatedMessage()
	if hasShownEliminated then return end
	hasShownEliminated = true
	vignetteVisible = true

	eliminatedLabel.Visible = true
	eliminatedLabel.TextTransparency = 1

	local fadeIn = TweenService:Create(
		eliminatedLabel,
		TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{TextTransparency = 0}
	)
	fadeIn:Play()

	-- Bordes rojos entran con fade
	fadeVignette(0, 0.4)
	startPulse()

	fadeIn.Completed:Connect(function()
		task.wait(2)

		local fadeOut = TweenService:Create(
			eliminatedLabel,
			TweenInfo.new(1, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
			{TextTransparency = 1}
		)
		fadeOut:Play()

		fadeOut.Completed:Connect(function()
			eliminatedLabel.Visible = false
		end)
	end)
end

-- Al volver a estar vivo (nueva ronda), la viñeta se apaga sola
local function hideEliminatedEffects()
	if not hasShownEliminated and not vignetteVisible then return end
	hasShownEliminated = false
	vignetteVisible = false
	stopPulse()
	fadeVignette(1, 0.6)
end

hudUpdateEvent.OnClientEvent:Connect(function(data)
	if data.statusText == "starting" then
		timeLabel.Text = "🚀 Empieza en " .. data.timeRemaining .. "s"
	elseif data.statusText == "ended" then
		timeLabel.Text = "🔄 Reinicio en " .. data.timeRemaining .. "s"
	else
		timeLabel.Text = "⏱️ " .. data.timeRemaining .. "s"
	end

	heightLabel.Text = "📏 Altura: " .. data.height .. "m"
	aliveLabel.Text = "👥 Vivos: " .. data.playersAlive

	if data.eliminated then
		showEliminatedMessage()
	else
		hideEliminatedEffects()
	end
end)

print("[HudController] HUD inicializado")