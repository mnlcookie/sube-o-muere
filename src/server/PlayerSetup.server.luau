-- PlayerSetup.server.luau
-- Configura el movimiento del personaje cada vez que aparece (spawn)
print("PRUEBA: PlayerSetup está corriendo")
local Players = game:GetService("Players")

local WALK_SPEED = 20
local JUMP_POWER = 60

local function onCharacterAdded(character)
	local humanoid = character:WaitForChild("Humanoid")

	humanoid.WalkSpeed = WALK_SPEED
    humanoid.UseJumpPower = true
	humanoid.JumpPower = JUMP_POWER
end

local function onPlayerAdded(player)
	player.CharacterAdded:Connect(onCharacterAdded)

	if player.Character then
		onCharacterAdded(player.Character)
	end
end

Players.PlayerAdded:Connect(onPlayerAdded)

for _, player in ipairs(Players:GetPlayers()) do
	onPlayerAdded(player)
end