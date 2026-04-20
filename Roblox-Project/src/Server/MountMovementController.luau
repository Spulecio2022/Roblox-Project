-- ServerScriptService/MountMovementController
print("[MountMovementController] Script starting...")

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountMovementEvent = ReplicatedStorage:WaitForChild("MountMovementEvent")
local MountAnimationStateEvent = ReplicatedStorage:WaitForChild("MountAnimationStateEvent")
local AnimationDictionary = require(ReplicatedStorage:WaitForChild("MountAnimationDictionary"))

-- Per-mount state table, only for mounts that are currently mounted
local MountStates = {}

-- Helper to set up physics and animation controller for a mount
local function setupMount(mountModel)
	if not mountModel:IsA("Model") then return end
	local mountName = mountModel.Name
	local animAssets = AnimationDictionary[mountName] or {}

	-- Find seat
	local seat = mountModel:FindFirstChildWhichIsA("VehicleSeat")
	if not seat then return end

	-- Use seat as primary part
	if not mountModel.PrimaryPart then
		mountModel.PrimaryPart = seat
	end
	local primary = mountModel.PrimaryPart

	-- BodyVelocity
	local bv = primary:FindFirstChild("MountBV")
	if not bv then
		bv = Instance.new("BodyVelocity")
		bv.Name = "MountBV"
		bv.MaxForce = Vector3.new(1e5, 0, 1e5)
		bv.P = 1000
		bv.Velocity = Vector3.new(0, 0, 0)
		bv.Parent = primary
	end

	-- BodyGyro
	local bg = primary:FindFirstChild("MountBG")
	if not bg then
		bg = Instance.new("BodyGyro")
		bg.Name = "MountBG"
		bg.MaxTorque = Vector3.new(0, 1e5, 0)
		bg.P = 3000
		bg.CFrame = primary.CFrame
		bg.Parent = primary
	end

	-- AnimationController
	local animationController = mountModel:WaitForChild("AnimationController",0.3)
	if not animationController then
		animationController = Instance.new("AnimationController")
		animationController.Name = "AnimationController"
		animationController.Parent = mountModel
	end

	-- Helper to get/create Animation instance
	local function getOrCreateAnim(animType)
		local animId = animAssets[animType]
		if not animId then return nil end
		local anim = animationController:WaitForChild(animType .. "Anim",0.3)
		if not anim then
			anim = Instance.new("Animation")
			anim.Name = animType .. "Anim"
			anim.AnimationId = animId
			anim.Parent = animationController
		end
		return anim
	end

	-- Helper to get/create AnimationTrack
	local function getOrCreateTrack(animType)
		local track = animationController:FindFirstChild(animType .. "Track")
		if not track then
			local anim = getOrCreateAnim(animType)
			if anim then
				track = animationController:LoadAnimation(anim)
				track.Name = animType .. "Track"
				track.Looped = true
			end
		end
		return track
	end

	local idleTrack = getOrCreateTrack("idle")
	local trotTrack = getOrCreateTrack("trot")

	-- Store state for this mount
	MountStates[mountModel] = {
		model = mountModel,
		seat = seat,
		primary = primary,
		bv = bv,
		bg = bg,
		animationController = animationController,
		idleTrack = idleTrack,
		trotTrack = trotTrack,
		movementInputs = {},
		lastMountedUserId = nil,
		lastAnimState = "idle",
		active = true, -- mark as active
	}
end

-- Only set up a mount when a player interacts with it via movement event
MountMovementEvent.OnServerEvent:Connect(function(player, mountModel, moveVec)
	if not mountModel then return end
	if not MountStates[mountModel] then
		setupMount(mountModel)
	end
	-- Ensure the mount is marked as active when movement input is received
	if MountStates[mountModel] then
		MountStates[mountModel].active = true	
	end
	if moveVec and typeof(moveVec) == "Vector3" then
		MountStates[mountModel].movementInputs[player.UserId] = Vector3.new(moveVec.X, 0, moveVec.Z)
		--print("[MountMovementController] Received input from", player.Name, "for mount", mountModel.Name, ":", moveVec)
	end
end)

-- Helper to broadcast animation state for a mount
local function broadcastAnimationState(mountModel, animState)
	MountAnimationStateEvent:FireAllClients(mountModel, animState)
end

-- Heartbeat: process only active mounts
RunService.Heartbeat:Connect(function(dt)
	for mountModel, state in MountStates do
		-- Always keep the mount active so it can resume following after dismount
		-- Remove any logic that sets state.active = false after dismount

		local seat = state.seat
		local primary = state.primary
		local bv = state.bv
		local bg = state.bg
		local idleTrack = state.idleTrack
		local trotTrack = state.trotTrack
		local movementInputs = state.movementInputs
		local lastMountedUserId = state.lastMountedUserId
		local lastAnimState = state.lastAnimState

		local mounted = false
		local occupantUserId = nil
		if seat.Occupant then
			mounted = true
			for _, player in Players:GetPlayers() do
				if player.Character and player.Character:FindFirstChild("Humanoid") == seat.Occupant then
					occupantUserId = player.UserId
					break
				end
			end
		elseif seat:FindFirstChild("SeatWeld") then
			mounted = true
			for _, player in Players:GetPlayers() do
				if player.Character and seat:FindFirstChild("SeatWeld").Part1 and player.Character == seat:FindFirstChild("SeatWeld").Part1.Parent then
					occupantUserId = player.UserId
					break
				end
			end
		end

		if not mounted then
			if lastMountedUserId ~= nil then
				print("[MountMovementController] Dismounted from", mountModel.Name, ", clearing movement input priorities.")
				state.movementInputs = {}
				state.lastMountedUserId = nil
				-- DO NOT deactivate the mount after dismount, allow follow logic to resume
				-- state.active = false -- (REMOVED)
			end
			-- Zero horizontal velocity, preserve vertical velocity
			bv.Velocity = Vector3.new(0, bv.Velocity.Y, 0)
			if lastAnimState ~= "idle" then
				if trotTrack and trotTrack.IsPlaying then trotTrack:Stop() end
				if idleTrack and not idleTrack.IsPlaying then idleTrack:Play() end
				state.lastAnimState = "idle"
				broadcastAnimationState(mountModel, "idle")
			end
			continue
		end

		if primary:GetAttribute("IsJumping") then
			continue
		end

		if occupantUserId then
			state.lastMountedUserId = occupantUserId
			local player = Players:GetPlayerByUserId(occupantUserId)
			if player and player.Character and player.Character:FindFirstChild("Humanoid") then
				local hum = player.Character.Humanoid
				hum.JumpPower = 0
				hum.AutoJumpEnabled = false

				local input = movementInputs[occupantUserId] or Vector3.new(0, 0, 0)
				local speed = 30

				if input.Magnitude > 0 then
					local moveDir = input.Unit
					local currentY = bv.Velocity.Y
					bv.Velocity = (moveDir * speed) + Vector3.new(0, currentY, 0)

					local currentPos = primary.Position
					local correction = CFrame.Angles(0, math.rad(-90), 0)
					local targetCFrame = CFrame.fromMatrix(currentPos, moveDir, Vector3.new(0,1,0)) * correction

					bg.MaxTorque = Vector3.new(1e5, 1e5, 1e5)
					bg.P = 10000 -- Increased for faster turning
					bg.CFrame = bg.CFrame:Lerp(targetCFrame, math.clamp(5 * dt, 0, 1)) -- Increased multiplier for faster turning

					if lastAnimState ~= "trot" then
						if idleTrack and idleTrack.IsPlaying then idleTrack:Stop() end
						if trotTrack and not trotTrack.IsPlaying then trotTrack:Play() end
						state.lastAnimState = "trot"
						broadcastAnimationState(mountModel, "trot")
					end

					--print("[MountMovementController] Moving mount", mountModel.Name, "with velocity", bv.Velocity)
				else
					-- Zero horizontal velocity, preserve vertical velocity
					local currentY = bv.Velocity.Y
					bv.Velocity = Vector3.new(0, currentY, 0)
					if lastAnimState ~= "idle" then
						if trotTrack and trotTrack.IsPlaying then trotTrack:Stop() end
						if idleTrack and not idleTrack.IsPlaying then idleTrack:Play() end
						state.lastAnimState = "idle"
						broadcastAnimationState(mountModel, "idle")
					end
				end
			end
		else
			-- Zero horizontal velocity, preserve vertical velocity
			bv.Velocity = Vector3.new(0, bv.Velocity.Y, 0)
			if lastAnimState ~= "idle" then
				if trotTrack and trotTrack.IsPlaying then trotTrack:Stop() end
				if idleTrack and not idleTrack.IsPlaying then idleTrack:Play() end
				state.lastAnimState = "idle"
				broadcastAnimationState(mountModel, "idle")
			end
		end
	end
end)

print("[MountMovementController] Script finished setup...")

