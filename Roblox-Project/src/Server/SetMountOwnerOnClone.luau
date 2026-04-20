-- ServerScriptService/SetMountOwnerOnClone
-- Sets the Owner attribute on a mount model when it is cloned for a player
print("[SetMountOwnerOnClone] Starting script...")

local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")

Workspace.ChildAdded:Connect(function(child)
	if child:IsA("Model") and child:GetAttribute("OriginalMountName") then
		-- Only set Owner if not already set
		if not child:GetAttribute("Owner") then
			-- Try to find the player who owns this mount
			-- This assumes the mount is named with the player's name or has some reference
			-- If you have a better way to associate, replace this logic accordingly
			for _, player in Players:GetPlayers() do
				if child.Name == player.Name .. "_Mount" or child.Name == player.Name then
					child:SetAttribute("Owner", player.UserId)
					print("[SetMountOwnerOnClone] Set Owner for mount", child.Name, "to", player.Name)
					break
				end
			end
		end
	end
end)

print("[SetMountOwnerOnClone] Script finished setup...")

