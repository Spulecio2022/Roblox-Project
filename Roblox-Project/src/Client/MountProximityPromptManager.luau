-- StarterPlayerScripts/MountProximityPromptManager
-- Handles enabling/disabling proximity prompts for mounts based on ownership
print("[LocalScriptProximityManager] Starting script...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local player = Players.LocalPlayer
local MountEvent = ReplicatedStorage:WaitForChild("MountEvent")

-- Helper to setup proximity prompt for a mount model
local function SetupProximityPrompt(mountModel)
	if not mountModel:IsA("Model") then return end
	if not mountModel:GetAttribute("OriginalMountName") then return end

	local function trySetup()
		local ownerUserId = mountModel:GetAttribute("Owner")
		local seat = mountModel:WaitForChild("VehicleSeat",.2)
		if not seat then
			-- Try to find seat among descendants
			for _, desc in mountModel:GetDescendants() do
				if desc:IsA("VehicleSeat") then
					seat = desc
					break
				end
			end
		end
		if seat then
			for _, prompt in seat:GetChildren() do
				if prompt:IsA("ProximityPrompt") then
					if ownerUserId == player.UserId then
						prompt.Enabled = true
						-- Connect only once
						if not prompt:GetAttribute("ListenerConnected") then
							prompt.Triggered:Connect(function()
								MountEvent:FireServer(seat)
							end)
							prompt:SetAttribute("ListenerConnected", true)
						end
					else
						prompt.Enabled = false
					end
				end
			end
		end
	end

	-- Try immediately
	trySetup()

	-- Listen for Owner attribute changes
	if not mountModel:GetAttribute("Owner") then
		mountModel:GetAttributeChangedSignal("Owner"):Connect(function()
			trySetup()
		end)
	end

	-- Listen for VehicleSeat or ProximityPrompt being added later
	mountModel.DescendantAdded:Connect(function(descendant)
		if descendant:IsA("VehicleSeat") or descendant:IsA("ProximityPrompt") then
			trySetup()
		end
	end)
end

-- Initial setup for all mounts in Workspace
for _, mountModel in Workspace:GetChildren() do
	SetupProximityPrompt(mountModel)
end

-- Listen for new mounts being added to Workspace
Workspace.ChildAdded:Connect(function(child)
	SetupProximityPrompt(child)
end)
print("[LocalScriptProximityManager] Script finished setup...")

