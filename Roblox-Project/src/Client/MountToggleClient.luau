local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PlayerMountToggleEvent = ReplicatedStorage:WaitForChild("PlayerMountToggleEvent")
local UserInputService = game:GetService("UserInputService")
local LocalPlayer = game:GetService("Players").LocalPlayer

local mountName = "feretrobloxgamemodelRIGGED" -- Change this to the mount you want to spawn

local mountActive = false

print("[MountToggleClient] Script starting...")

UserInputService.InputBegan:Connect(function(input, gameProcessed)
    if gameProcessed then return end
    if input.KeyCode == Enum.KeyCode.Q then
        mountActive = not mountActive
        print("[MountToggleClient] Q pressed by", LocalPlayer.Name, "mountActive:", mountActive)
        print("[MountToggleClient] Firing PlayerMountToggleEvent with mountName:", mountName, "activate:", mountActive)
        PlayerMountToggleEvent:FireServer(mountName, mountActive)
    end
end)

print("[MountToggleClient] Script finished setup...")

