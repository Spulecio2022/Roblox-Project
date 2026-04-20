-- InitializeMountWeld: Welds VehicleSeat to RootPart for all mounts in Workspace, including dynamically spawned ones
print("[InitializeMountWeld] Script Starting...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountWeldEvent = ReplicatedStorage:WaitForChild("MountWeldEvent")
local SetOriginalMountName = require(ReplicatedStorage:WaitForChild("SetOriginalMountName"))
local Workspace = game:GetService("Workspace")

-- Helper to weld seat to root part
local function weldSeatToRoot(mountModel)
	if not mountModel or not mountModel:IsA("Model") then return end
	-- Only apply to models with the "OriginalMountName" attribute (i.e., spawned mounts)
	if not mountModel:GetAttribute("OriginalMountName") then return end

	local seat = mountModel:FindFirstChildWhichIsA("VehicleSeat")
	if not seat then
		warn("[InitializeMountWeld] VehicleSeat not found in mount model: " .. mountModel.Name)
		return
	end
	local rootPart = mountModel:FindFirstChild("RootPart")
	if not rootPart then
		warn("[InitializeMountWeld] RootPart not found in mount model: " .. mountModel.Name)
		return
	end
	local weldName = mountModel.Name .. "_SeatWeld"
	local existingWeld = seat:FindFirstChild(weldName)
	if not existingWeld then
		local weld = Instance.new("WeldConstraint")
		weld.Name = weldName
		weld.Part0 = seat
		weld.Part1 = rootPart
		weld.Parent = seat
	end
end

-- Weld all existing mounts in Workspace at startup
for _, child in Workspace:GetChildren() do
	if child:IsA("Model") and child:GetAttribute("OriginalMountName") then
		weldSeatToRoot(child)
	end
end

-- Listen for new mounts being added to Workspace
Workspace.ChildAdded:Connect(function(child)
	if child:IsA("Model") and child:GetAttribute("OriginalMountName") then
		weldSeatToRoot(child)
	end
end)

-- Optionally, listen for remote event to weld a specific mount
MountWeldEvent.OnServerEvent:Connect(function(player, mountModel)
	weldSeatToRoot(mountModel)
end)

print("[InitializeMountWeld] Script finished setup...")