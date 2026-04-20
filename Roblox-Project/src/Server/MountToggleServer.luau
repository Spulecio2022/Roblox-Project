print("[MountToggleServer] Script starting...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountsFolder = ReplicatedStorage:FindFirstChild("Mounts")
local PlayerMountToggleEvent = ReplicatedStorage:WaitForChild("PlayerMountToggleEvent")
local SetOriginalMountName = require(ReplicatedStorage:WaitForChild("SetOriginalMountName"))
local MountWeldEvent = ReplicatedStorage:WaitForChild("MountWeldEvent")

-- Table to keep track of each player's spawned mount
local playerMounts = {}

PlayerMountToggleEvent.OnServerEvent:Connect(function(player, mountName, activate)
    print("[MountToggleServer] Received toggle event from", player.Name, "mountName:", mountName, "activate:", activate)
    -- Remove previous mount if exists
	
	if playerMounts[player] then
        if playerMounts[player].Parent then
            print("[MountToggleServer] Destroying previous mount for", player.Name)
            playerMounts[player]:Destroy()
        end
        playerMounts[player] = nil
	end

    if activate then
        local mountTemplate = MountsFolder and MountsFolder:FindFirstChild(mountName)
        if mountTemplate then
            print("[MountToggleServer] Cloning mount:", mountName, "for", player.Name)
            local mountClone = mountTemplate:Clone()
            -- Set mount position near the player
            local character = player.Character
            if character and character:FindFirstChild("HumanoidRootPart") then
                local root = character.HumanoidRootPart
                local spawnCFrame = root.CFrame * CFrame.new(5, 0, 0) -- Offset to the side
                if mountClone:FindFirstChild("RootPart") then
                    mountClone:PivotTo(spawnCFrame)
                end
            end
            mountClone.Name = player.Name .. "_Mount"
            SetOriginalMountName.SetOriginalMountName(mountClone, mountName) -- Store original model name
            mountClone.Parent = game.Workspace -- Parent to Workspace so it appears in the world
            playerMounts[player] = mountClone

            print("[MountToggleServer] Mount clone parented to Workspace for", player.Name)
        else
            warn("[MountToggleServer] Mount template not found for", mountName)
        end
    end
end)

-- Clean up mount when player leaves
game:GetService("Players").PlayerRemoving:Connect(function(player)
    if playerMounts[player] then
        if playerMounts[player].Parent then
            print("[MountToggleServer] Cleaning up mount for", player.Name)
            playerMounts[player]:Destroy()
        end
        playerMounts[player] = nil
    end
end)

print("[MountToggleServer] Script finished setup...")

