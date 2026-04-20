game.Players.PlayerAdded:Connect(function(player)
	local leaderstats = Instance.new("Folder", player)
	leaderstats.Name = "leaderstats"
	
	local hasTycoon = Instance.new("BoolValue", player)
	hasTycoon.Name = "HasTycoon"
	hasTycoon.Value = false
end)
