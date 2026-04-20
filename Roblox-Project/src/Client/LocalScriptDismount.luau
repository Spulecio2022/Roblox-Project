-- StarterPlayerScripts/MountedDismountControl.lua
print("[LocalScriptDismount] Starting script...")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local DismountEvent = ReplicatedStorage:WaitForChild("DismountEvent")
local MountedEvent = ReplicatedStorage:WaitForChild("MountedEvent")

local isMounted = false
local currentMountModel = nil

MountedEvent.OnClientEvent:Connect(function(mounted, mountModel)
	isMounted = mounted
	if mounted then
		currentMountModel = mountModel
		print("[MountedDismountControl] Player is now mounted on", mountModel and mountModel.Name or "nil")
	else
		currentMountModel = nil
		print("[MountedDismountControl] Player is no longer mounted.")
	end
end)

local function onEPressed(actionName, inputState, inputObject)
	if inputState == Enum.UserInputState.Begin then
		if isMounted and currentMountModel then
			print("[MountedDismountControl] E pressed: requesting dismount for", currentMountModel.Name)
			DismountEvent:FireServer(currentMountModel)
			return Enum.ContextActionResult.Sink
		end
	end
	return Enum.ContextActionResult.Pass
end

ContextActionService:BindAction("Dismount", onEPressed, false, Enum.KeyCode.E)

print("[LocalScriptDismount] Script finished setup...")

