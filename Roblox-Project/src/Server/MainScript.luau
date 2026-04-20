-- ServerScriptService/MainScript
-- Handles mounting for any mount model provided by the master script

print("[MainScript] Starting script...")

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local PhysicsService = game:GetService("PhysicsService")
local MountEvent = ReplicatedStorage:WaitForChild("MountEvent")
local MountedEvent = ReplicatedStorage:WaitForChild("MountedEvent")

-- Helper function to weld all relevant parts to Cube (mount root)
local function WeldPartsToRoot(mountModel, rootPart)
	for _, part in mountModel:GetDescendants() do
		if part:IsA("BasePart") and part ~= rootPart then
			if not rootPart:FindFirstChild(part.Name .. "_Weld") then
				local weld = Instance.new("WeldConstraint")
				weld.Name = part.Name .. "_Weld"
				weld.Part0 = rootPart
				weld.Part1 = part
				weld.Parent = rootPart
			end
		end
	end
end

-- Main mounting logic function for a single mount
local function MountPlayerToMount(player, seat)
	if not seat or not (seat:IsA("Seat") or seat:IsA("VehicleSeat")) then
		warn("[MainScript] Invalid seat received from", player.Name)
		return
	end

	-- Get the mount model from the seat's parent
	local mountModel = seat.Parent
	if not mountModel or not mountModel:IsA("Model") then
		warn("[MainScript] Invalid mount model for seat:", seat)
		return
	end

	-- Only apply to models with the "OriginalMountName" attribute (i.e., spawned mounts)
	if not mountModel:GetAttribute("OriginalMountName") then
		warn("[MainScript] Model does not have OriginalMountName attribute: " .. mountModel.Name)
		return
	end

	local character = player.Character or player.CharacterAdded:Wait()
	local humanoid = character:FindFirstChild("Humanoid")
	local hrp = character:FindFirstChild("HumanoidRootPart")
	if not (humanoid and hrp) then 
		return 
	end

	-- Unanchor every BasePart in the mount model so it can move.
	for _, part in mountModel:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end
	print("[MainScript] Unanchored all parts for", player.Name)

	local prompt = seat:FindFirstChildWhichIsA("ProximityPrompt")
	if prompt then
		prompt.Enabled = false
		print("[MainScript] ProximityPrompt disabled for", player.Name)
	end

	-- Set the PrimaryPart of the mount if not already set.
	if not mountModel.PrimaryPart then
		mountModel.PrimaryPart = seat
	end

	-- Use Cube as the root part for welding and mounting logic
	local rootPart = mountModel:FindFirstChild("Cube")
	if not rootPart then
		warn("[MainScript] Cube (root) not found in mount model:", mountModel.Name)
		return
	end

	-- Weld all relevant parts to Cube (avoid duplicate welds)
	WeldPartsToRoot(mountModel, rootPart)
	print("[MainScript] Welded the mount model together for", player.Name)

	-- Reposition the player relative to the seat.
	local fixedOffset = CFrame.new(0, 1, 0)  -- Adjust as needed.
	hrp.CFrame = seat.CFrame * fixedOffset
	print("[MainScript] Set HRP CFrame to:", hrp.CFrame)

	-- Immediately clear velocity.
	hrp.AssemblyLinearVelocity = Vector3.new(0, 0, 0)
	hrp.AssemblyAngularVelocity = Vector3.new(0, 0, 0)

	-- Force seated state.
	humanoid:ChangeState(Enum.HumanoidStateType.Seated)
	humanoid.Sit = true
	print("[MainScript] Forced seating for", player.Name)

	-- Create a weld between the seat and player if not already present.
	if not seat:FindFirstChild("SeatWeld") then
		local weld = Instance.new("WeldConstraint")
		weld.Name = "SeatWeld"
		weld.Part0 = seat
		weld.Part1 = hrp
		weld.Parent = seat
		print("[MainScript] Created SeatWeld for", player.Name)
	end

	-- Ensure all parts are unanchored to allow movement
	for _, part in mountModel:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored = false
		end
	end

	-- After finishing mounting (welding, repositioning, etc.)
	MountedEvent:FireClient(player, true, mountModel)
end

-- Only mount the specific seat/model the player interacts with.

MountEvent.OnServerEvent:Connect(function(player, seat)
	print("[MainScript] Received object from", player.Name, ":", seat, "and its class is", seat.ClassName)
	-- Only mount the specific seat the player interacted with
	MountPlayerToMount(player, seat)
end)

print("[MainScript] Script finished setup...")

