-- SpectatorController.client.luau
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")

local player = Players.LocalPlayer
local camera = workspace.CurrentCamera

local RemoteEvents = require(ReplicatedStorage.Shared.RemoteEvents)

local spectating = false
local cameraSpeed = 60
local dragging = false
local lastMousePos = nil

local function startSpectatorCamera()
	spectating = true
	camera.CameraType = Enum.CameraType.Scriptable

	local character = player.Character
	if character and character:FindFirstChild("HumanoidRootPart") then
		camera.CFrame = character.HumanoidRootPart.CFrame + Vector3.new(0, 5, 0)
	end

	print("[Spectator] Modo espectador activado")
end

local function stopSpectatorCamera()
	spectating = false
	camera.CameraType = Enum.CameraType.Custom
	print("[Spectator] Modo espectador desactivado")
end

RunService.RenderStepped:Connect(function(deltaTime)
	if not spectating then return end

	local moveVector = Vector3.new()

	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		moveVector = moveVector + camera.CFrame.LookVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		moveVector = moveVector - camera.CFrame.LookVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		moveVector = moveVector - camera.CFrame.RightVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		moveVector = moveVector + camera.CFrame.RightVector
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.Space) then
		moveVector = moveVector + Vector3.new(0, 1, 0)
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) then
		moveVector = moveVector - Vector3.new(0, 1, 0)
	end

	if moveVector.Magnitude > 0 then
		moveVector = moveVector.Unit * cameraSpeed * deltaTime
		camera.CFrame = camera.CFrame + moveVector
	end
end)

UserInputService.InputBegan:Connect(function(input)
	if not spectating then return end
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		dragging = true
		lastMousePos = UserInputService:GetMouseLocation()
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton2 then
		dragging = false
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not spectating or not dragging then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		local currentPos = UserInputService:GetMouseLocation()
		local delta = currentPos - lastMousePos
		lastMousePos = currentPos

		local rotationSpeed = 0.3
		local newCFrame = camera.CFrame
			* CFrame.Angles(0, math.rad(-delta.X * rotationSpeed), 0)
		newCFrame = newCFrame * CFrame.Angles(math.rad(-delta.Y * rotationSpeed), 0, 0)

		camera.CFrame = newCFrame
	end
end)

RemoteEvents.EnterSpectatorMode.OnClientEvent:Connect(startSpectatorCamera)
RemoteEvents.ExitSpectatorMode.OnClientEvent:Connect(stopSpectatorCamera)

print("[SpectatorController] Script iniciado")