-- ServerScriptService/DismountHandler
-- Handles dismounting for a specific mount model the player interacted with
print("[DismountHandler] Script starting...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local DismountEvent = ReplicatedStorage:WaitForChild("DismountEvent")
local MountedEvent = ReplicatedStorage:WaitForChild("MountedEvent")

-- Helper function to remove welds between player and mount
local function RemoveSeatWeld(seat, hrp)
	if seat and hrp then
		local weld = seat:FindFirstChild("SeatWeld")
		if weld then
			weld:Destroy()
		end
	end
end

-- Dismount logic for a single mount model
local function DismountPlayerFromMount(player, mountModel)
	if not mountModel or not mountModel:IsA("Model") then
		warn("[DismountHandler] Invalid mount model for dismount:", mountModel)
		return
	end

	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:FindFirstChild("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and hrp) then 
		return 
	end

	-- Find the seat in the mount model
	local seat = nil
	for _, obj in mountModel:GetDescendants() do
		if obj:IsA("Seat") or obj:IsA("VehicleSeat") then
			seat = obj
			break
		end
	end

	-- Remove weld between seat and player
	RemoveSeatWeld(seat, hrp)


	-- Re-enable proximity prompt if present
	if seat then
		local prompt = seat:FindFirstChildWhichIsA("ProximityPrompt")
		if prompt then
			prompt.Enabled = true
		end
	end

	-- Reset humanoid state
	humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	humanoid.Sit = false

	-- Notify client that player is dismounted
	MountedEvent:FireClient(player, false, mountModel)
end

DismountEvent.OnServerEvent:Connect(function(player, mountModel)
	-- Only dismount the specific mount model the player interacted with
	DismountPlayerFromMount(player, mountModel)
end)

print("[DismountHandler] Script finished setup...")