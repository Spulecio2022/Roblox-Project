-- ServerScriptService/AssignRiderCollisionGroup
-- Assigns all player character parts to the "Rider" collision group upon joining
print("[AssignRiderCollissionGroup] Script Starting")

local PhysicsService = game:GetService("PhysicsService")
local Players = game:GetService("Players")

local function setCharacterCollisionGroup(character)
	for _, part in character:GetDescendants() do
		if part:IsA("BasePart") then
			if part.CollisionGroup ~= "Rider" then
				part.CollisionGroup = "Rider"
			end
		end
	end
end

Players.PlayerAdded:Connect(function(player)
	player.CharacterAdded:Connect(function(character)
		setCharacterCollisionGroup(character)
	end)
end)

-- Also handle existing players in case script is added after some have joined
for _, player in Players:GetPlayers() do
	if player.Character then
		setCharacterCollisionGroup(player.Character)
	end
	player.CharacterAdded:Connect(function(character)
		setCharacterCollisionGroup(character)
	end)
end

print("[AssignRiderCollisionGroup] Script finished setup...")
