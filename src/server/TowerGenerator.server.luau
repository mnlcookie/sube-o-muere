-- TowerGenerator.server.luau
-- Llama al módulo compartido para generar la torre por primera vez al iniciar el juego.
-- La lógica de generación vive en src/shared/TowerGeneratorModule.luau para que
-- también pueda ser reutilizada por el RoundManager cuando la ronda reinicia.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TowerGeneratorModule = require(ReplicatedStorage.Shared.TowerGeneratorModule)

TowerGeneratorModule.generateTower()

print("[TowerGenerator] Generación inicial completada.")