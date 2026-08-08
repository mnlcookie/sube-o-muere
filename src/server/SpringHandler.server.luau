-- SpringHandler.server.luau
local Workspace = game:GetService("Workspace")
local BOUNCE_FORCE = 130
local FORWARD_BOOST = 30
local COOLDOWN = 1

local function setupSpring(springPart)
	print("[SpringHandler] Resorte conectado:", springPart.Name)

	-- Asegura que el material sea Neon (por si el chunk fijo no lo tenía)
	springPart.Material = Enum.Material.Neon

	-- Aura de partículas amarillas
	local particleEmitter = Instance.new("ParticleEmitter")
	particleEmitter.Color = ColorSequence.new(Color3.fromRGB(255, 221, 0))
	particleEmitter.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(1, 0)
	})
	particleEmitter.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.3),
		NumberSequenceKeypoint.new(1, 1)
	})
	particleEmitter.Lifetime = NumberRange.new(0.8, 1.2)
	particleEmitter.Rate = 40
	particleEmitter.Speed = NumberRange.new(3, 6)
	particleEmitter.SpreadAngle = Vector2.new(15, 15)
	particleEmitter.Parent = springPart

	-- Luz suave que ilumina el área
	local pointLight = Instance.new("PointLight")
	pointLight.Color = Color3.fromRGB(255, 221, 0)
	pointLight.Brightness = 2
	pointLight.Range = 12
	pointLight.Parent = springPart

	local debounce = false

	springPart.Touched:Connect(function(hit)
		if debounce then return end

		local character = hit.Parent
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid then return end

		local rootPart = character:FindFirstChild("HumanoidRootPart")
		if not rootPart then return end

		debounce = true
		print("[SpringHandler] 🚀 Lanzando a", character.Name)

		local currentVelocity = rootPart.AssemblyLinearVelocity
		local horizontalVelocity = Vector3.new(currentVelocity.X, 0, currentVelocity.Z)
		local lookDirection = rootPart.CFrame.LookVector

		rootPart.CFrame = rootPart.CFrame + Vector3.new(0, 2, 0)

		humanoid.PlatformStand = true
		rootPart.AssemblyLinearVelocity = horizontalVelocity
			+ (lookDirection * FORWARD_BOOST)
			+ Vector3.new(0, BOUNCE_FORCE, 0)

		task.wait(0.25)
		humanoid.PlatformStand = false

		task.wait(COOLDOWN)
		debounce = false
	end)
end

local tower = Workspace:WaitForChild("Tower", 15)
if not tower then
	warn("[SpringHandler] ⚠️ No se encontró Workspace.Tower")
	return
end

for _, part in ipairs(tower:GetDescendants()) do
	if part:IsA("BasePart") and part.Name:match("^Spring") then
		setupSpring(part)
	end
end

tower.DescendantAdded:Connect(function(part)
	if part:IsA("BasePart") and part.Name:match("^Spring") then
		setupSpring(part)
	end
end)