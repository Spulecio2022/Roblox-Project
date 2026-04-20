-- ServerScriptService/JumpHandler.lua
print("[JumpHandler] Script starting...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountJumpEvent = ReplicatedStorage:WaitForChild("MountJumpEvent")

-- Jump logic function for a single mount
local function JumpMount(player, mountModel)
	if not mountModel or not mountModel:IsA("Model") then
		warn("[JumpHandler] Invalid mount model received!")
		return
	end

	-- Only apply to models with the "OriginalMountName" attribute (i.e., spawned mounts)
	if not mountModel:GetAttribute("OriginalMountName") then
		warn("[JumpHandler] Model does not have OriginalMountName attribute: " .. mountModel.Name)
		return
	end

	local seat = mountModel:FindFirstChildWhichIsA("VehicleSeat")
	if not seat then 
		warn("[JumpHandler] VehicleSeat not found in mount model: " .. mountModel.Name)
		return 
	end

	local primaryPart = mountModel:FindFirstChild("RootPart") or seat

	-- Check for a jump cooldown.
	local currentTime = tick()
	local nextJumpTime = primaryPart:GetAttribute("NextJumpTime") or 0
	if currentTime < nextJumpTime then
		print("[JumpHandler] Jump request ignored: still in cooldown")
		return
	end

	-- Set a cooldown interval (change 1.0 to whatever duration suits your mount).
	primaryPart:SetAttribute("NextJumpTime", currentTime + 1.0)

	-- Ensure MountBV exists before applying jump
	local bv = primaryPart:FindFirstChild("MountBV")
	if not bv then
		bv = Instance.new("BodyVelocity")
		bv.Name = "MountBV"
		bv.MaxForce = Vector3.new(1e5, 0, 1e5)
		bv.P = 1000
		bv.Velocity = Vector3.new(0, 0, 0)
		bv.Parent = primaryPart
		print("[JumpHandler] Created MountBV for " .. mountModel.Name)
	end

	-- Use the existing movement BV hack to apply an upward impulse.
	local jumpVelocity = 70  -- Adjust upward speed as needed.
	if bv then
		-- Preserve the current horizontal velocity.
		local currentHorizontal = Vector3.new(bv.Velocity.X, 0, bv.Velocity.Z)
		-- Temporarily allow the BV to affect Y.
		bv.MaxForce = Vector3.new(1e5, 1e5, 1e5)
		bv.Velocity = currentHorizontal + Vector3.new(0, jumpVelocity, 0)
		-- After a short time, disable Y influence so horizontal control resumes while gravity takes over.
		task.delay(0.1, function()
			if bv and bv.Parent then
				bv.MaxForce = Vector3.new(1e5, 0, 1e5)
			end
		end)
		print("[JumpHandler] Applied jump using modified BV to " .. mountModel.Name)
	else
		warn("[JumpHandler] No MountBV found on", primaryPart.Name)
	end
end

-- Listen for jump requests, expects (player, mountModel)
MountJumpEvent.OnServerEvent:Connect(function(player, mountModel)
	print("[JumpHandler] Received mount jump request from " .. player.Name)
	JumpMount(player, mountModel)
end)

print("[JumpHaandler] Script finished setup...")

