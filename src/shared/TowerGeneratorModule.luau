-- TowerGeneratorModule.luau
-- Módulo reutilizable que genera la torre. Se llama al inicio del juego
-- y también cada vez que una ronda reinicia (desde RoundManager).

local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local TowerChunks = ServerStorage:WaitForChild("TowerChunks")

local SECTION_ORDER = {
	"Seccion1_Tutorial",
}

local CHUNKS_PER_SECTION = 3
local SPRING_CHANCE = 0.5

local function pickRandomChunks(sectionFolder, amount)
	local allChunks = sectionFolder:GetChildren()

	local shuffled = {}
	for _, chunk in ipairs(allChunks) do
		table.insert(shuffled, chunk)
	end

	for i = #shuffled, 2, -1 do
		local j = math.random(i)
		shuffled[i], shuffled[j] = shuffled[j], shuffled[i]
	end

	local chosen = {}
	for i = 1, math.min(amount, #shuffled) do
		table.insert(chosen, shuffled[i])
	end

	return chosen
end

local function maybeAddSpring(chunkClone)
	if math.random() > SPRING_CHANCE then
		return
	end

	local platforms = {}
	for _, part in ipairs(chunkClone:GetDescendants()) do
		if part:IsA("BasePart") and part ~= chunkClone.PrimaryPart then
			table.insert(platforms, part)
		end
	end

	if #platforms == 0 then return end

	local chosenPlatform = platforms[math.random(1, #platforms)]

	local spring = Instance.new("Part")
	spring.Name = "Spring_Random"
	spring.Size = Vector3.new(6, 1, 6)
	spring.Anchored = true
	spring.CanCollide = true
	spring.CanTouch = true
	spring.Material = Enum.Material.Neon
	spring.Color = Color3.fromRGB(255, 221, 0)
	spring.Position = chosenPlatform.Position + Vector3.new(0, (chosenPlatform.Size.Y / 2) + 0.5, 0)
	spring.Parent = chunkClone
end

local function generateTower()
	print("[TowerGeneratorModule] Generando torre...")

	local towerFolder = Workspace:FindFirstChild("Tower")
	if towerFolder then
		towerFolder:ClearAllChildren()
	else
		towerFolder = Instance.new("Folder")
		towerFolder.Name = "Tower"
		towerFolder.Parent = Workspace
	end

	local currentHeight = Vector3.new(0, 5, 0)
	local chunkIndex = 0

	for _, sectionName in ipairs(SECTION_ORDER) do
		local sectionFolder = TowerChunks:FindFirstChild(sectionName)
		if not sectionFolder then
			warn("[TowerGeneratorModule] No se encontró la sección:", sectionName)
			continue
		end

		local chosenChunks = pickRandomChunks(sectionFolder, CHUNKS_PER_SECTION)

		for _, chunkTemplate in ipairs(chosenChunks) do
			local chunkClone = chunkTemplate:Clone()

			if not chunkClone.PrimaryPart then
				warn("[TowerGeneratorModule] El chunk", chunkClone.Name, "no tiene PrimaryPart, se salta.")
				chunkClone:Destroy()
				continue
			end

			chunkIndex = chunkIndex + 1

			local rotationY = (chunkIndex % 2 == 0) and 180 or 0
			local placementCFrame = CFrame.new(currentHeight) * CFrame.Angles(0, math.rad(rotationY), 0)

			chunkClone:PivotTo(placementCFrame)
			chunkClone.Parent = towerFolder

			maybeAddSpring(chunkClone)

			local offsetLocal = chunkClone:GetAttribute("NextChunkOffset") or Vector3.new(0, 40, 0)
			currentHeight = placementCFrame:PointToWorldSpace(offsetLocal)
		end
	end

	print("[TowerGeneratorModule] Torre generada. Altura final:", currentHeight.Y)

	return towerFolder
end

return {
	generateTower = generateTower,
}