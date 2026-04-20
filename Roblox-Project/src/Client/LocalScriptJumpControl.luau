-- StarterPlayerScripts/MountedJumpControl
print("[LocalScriptJumpControl] Starting Script...")
local ContextActionService = game:GetService("ContextActionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Players = game:GetService("Players")

local player = Players.LocalPlayer

-- Helper to safely get RemoteEvent, with warning if missing
local function getRemoteEvent(name)
	local event = ReplicatedStorage:FindFirstChild(name)
	if not event then
		warn("[LocalScriptJumpControl] RemoteEvent '" .. name .. "' not found in ReplicatedStorage!")
	end
	return event
end

-- RemoteEvents that must exist in ReplicatedStorage:
local MountJumpEvent = getRemoteEvent("MountJumpEvent")
local MountedEvent = getRemoteEvent("MountedEvent")  -- used to update mounting state

local isMounted = false  -- flag: true when the player is properly mounted
local currentMountModel = nil  -- track which mount we're on

-- Update our mounted state from the server.
if MountedEvent then
	MountedEvent.OnClientEvent:Connect(function(mounted, mountModel)
		isMounted = mounted
		if mounted then
			currentMountModel = mountModel
			print("[LocalScriptJumpControl] Mounted state is now TRUE. Mount:", mountModel and mountModel.Name or "nil")
		else
			currentMountModel = nil
			print("[LocalScriptJumpControl] Mounted state is now FALSE.")
		end
	end)
else
	warn("[LocalScriptJumpControl] MountedEvent not available, mounted state will not update!")
end

local function onSpacePressed(actionName, inputState, inputObject)
	if inputState == Enum.UserInputState.Begin then
		if isMounted and currentMountModel then
			print("[LocalScriptJumpControl] Space pressed while mounted – firing mount jump event for", currentMountModel.Name)
			if MountJumpEvent then
				MountJumpEvent:FireServer(currentMountModel)
			else
				warn("[LocalScriptJumpControl] MountJumpEvent not available, cannot fire jump event!")
			end
			-- Return Sink to prevent normal jump behavior.
			return Enum.ContextActionResult.Sink
		else
			print("[LocalScriptJumpControl] Space pressed but not mounted or no mountModel.")
		end
	end
	return Enum.ContextActionResult.Pass
end

-- Bind our custom Space key action.
ContextActionService:BindAction("MountedJumpControl", onSpacePressed, true, Enum.KeyCode.Space)

print("[LocalScriptJumpControl] Script finished setup for player:", player and player.Name or "nil")



