-- MovingPlatformHandler.server.luau
local Workspace = game:GetService("Workspace")
local TweenService = game:GetService("TweenService")

local MOVE_DISTANCE = 30
local MOVE_TIME = 2

print("[MovingPlatform] Script iniciado, buscando carpeta Tower...")

local function setupMovingPlatform(platform)
	print("[MovingPlatform] Configurando:", platform:GetFullName())

	platform.Anchored = false

	local centerPos = platform.Position
	local halfDistance = MOVE_DISTANCE / 2
	local startPos = centerPos - Vector3.new(halfDistance, 0, 0)
	local endPos = centerPos + Vector3.new(halfDistance, 0, 0)

	platform.Position = startPos

	local attachment = Instance.new("Attachment")
	attachment.Parent = platform

	local alignPosition = Instance.new("AlignPosition")
	alignPosition.Attachment0 = attachment
	alignPosition.Mode = Enum.PositionAlignmentMode.OneAttachment
	alignPosition.MaxForce = math.huge
	alignPosition.Responsiveness = 25
	alignPosition.Position = startPos
	alignPosition.Parent = platform

	local alignOrientation = Instance.new("AlignOrientation")
	alignOrientation.Attachment0 = attachment
	alignOrientation.Mode = Enum.OrientationAlignmentMode.OneAttachment
	alignOrientation.MaxTorque = math.huge
	alignOrientation.Responsiveness = 25
	alignOrientation.CFrame = platform.CFrame
	alignOrientation.Parent = platform

	local tweenInfo = TweenInfo.new(
		MOVE_TIME,
		Enum.EasingStyle.Sine,
		Enum.EasingDirection.InOut,
		-1,
		true
	)

	local tween = TweenService:Create(alignPosition, tweenInfo, {Position = endPos})
	tween:Play()
end

local tower = Workspace:WaitForChild("Tower", 15)
if not tower then
	warn("[MovingPlatform] No se encontró Workspace.Tower")
	return
end

local foundAny = false
for _, part in ipairs(tower:GetDescendants()) do
	if part:IsA("BasePart") and part.Name:match("^PlataformaMovil") then
		foundAny = true
		setupMovingPlatform(part)
	end
end

if not foundAny then
	warn("[MovingPlatform] No se encontró ninguna PlataformaMovil dentro de Tower.")
end

tower.DescendantAdded:Connect(function(part)
	if part:IsA("BasePart") and part.Name:match("^PlataformaMovil") then
		setupMovingPlatform(part)
	end
end)