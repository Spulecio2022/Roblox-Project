-- StarterPlayerScripts/LocalScriptMountAnimation
-- Listens for server animation state changes and plays the correct animation for any mount in Workspace

print("[LocalScriptMountAnimation] Starting script...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountAnimationStateEvent = ReplicatedStorage:WaitForChild("MountAnimationStateEvent")
local AnimationDictionary = require(ReplicatedStorage:WaitForChild("MountAnimationDictionary"))
local Workspace = game:GetService("Workspace")
local PlayerMountToggleEvent = ReplicatedStorage:WaitForChild("PlayerMountToggleEvent")

-- Table to store per-mount animation controllers and tracks
local MountAnimStates = {}

-- Helper to set up animation controller and tracks for a mount
local function setupMountAnimation(mountModel)
	if not mountModel:IsA("Model") then return end
	-- Only apply to models with the "OriginalMountName" attribute (i.e., spawned mounts)
	local originalMountName = mountModel:GetAttribute("OriginalMountName")
	if not originalMountName then return end

	local animAssets = AnimationDictionary[originalMountName] or {}
	-- AnimationController
	local animationController = mountModel:WaitForChild("AnimationController")
	if not animationController then
		print("[LocalScriptMountAnimation] AnimationController not found, creating new for:", mountModel.Name)
		animationController = Instance.new("AnimationController")
		animationController.Name = "AnimationController"
		animationController.Parent = mountModel
	else
		print("[LocalScriptMountAnimation] AnimationController found for:", mountModel.Name)
	end

	-- Helper to get/create Animation instance
	local function getOrCreateAnim(animType)
		local animId = animAssets[animType]
		if not animId then return nil end
		local anim = animationController:WaitForChild(animType .. "Anim",0.2)
		if not anim then
			anim = Instance.new("Animation")
			anim.Name = animType .. "Anim"
			anim.AnimationId = animId
			anim.Parent = animationController
		end
		return anim
	end

	-- Helper to get/create AnimationTrack, with retry for replication delays
	local function getOrCreateTrack(animType)
		local track = animationController:FindFirstChild(animType .. "Track")
		local tries = 0
		while not track and tries < 10 do
			local anim = getOrCreateAnim(animType)
			if anim then
				track = animationController:LoadAnimation(anim)
				track.Name = animType .. "Track"
				track.Looped = true
			end
			if not track then
				tries = tries + 1
				task.wait(0.1)
				print(tries)
			end
		end
		return track
	end

	local idleTrack = getOrCreateTrack("idle")
	local trotTrack = getOrCreateTrack("trot")

	MountAnimStates[mountModel] = {
		animationController = animationController,
		idleTrack = idleTrack,
		trotTrack = trotTrack,
		lastAnimState = nil,
	}
	
	-- Play idle by default, with retry if needed
	if idleTrack and not idleTrack.IsPlaying then
		idleTrack:Play()
		MountAnimStates[mountModel].lastAnimState = "idle"
	elseif not idleTrack then
		-- Try again after a short delay if idleTrack wasn't created
		task.spawn(function()
			local tries = 0
			local track
			while tries < 10 do
				track = getOrCreateTrack("idle")
				if track then
					MountAnimStates[mountModel].idleTrack = track
					if not track.IsPlaying then
						track:Play()
						MountAnimStates[mountModel].lastAnimState = "idle"
					end
					break
				end
				tries = tries + 1
				task.wait(0.1)
			end
		end)
	end
	
	print("Anim setup successful")
end

-- Initial setup for all spawned mounts in Workspace
for _, mountModel in Workspace:GetChildren() do
	setupMountAnimation(mountModel)
end

-- Listen for new mounts being added to Workspace
Workspace.ChildAdded:Connect(function(child)
	setupMountAnimation(child)
end)

-- Listen for mounts being removed from Workspace
Workspace.ChildRemoved:Connect(function(child)
	MountAnimStates[child] = nil
end)

-- Helper to play animation for a mount
local function playAnimation(mountModel, animState)
	local animStateData = MountAnimStates[mountModel]
	if not animStateData then return end
	if animState == animStateData.lastAnimState then return end
	local idleTrack = animStateData.idleTrack
	local trotTrack = animStateData.trotTrack

	if animState == "idle" then
		if trotTrack and trotTrack.IsPlaying then trotTrack:Stop() end
		if idleTrack and not idleTrack.IsPlaying then idleTrack:Play() end
	elseif animState == "trot" then
		if idleTrack and idleTrack.IsPlaying then idleTrack:Stop() end
		if trotTrack and not trotTrack.IsPlaying then trotTrack:Play() end
	end
	animStateData.lastAnimState = animState
end

MountAnimationStateEvent.OnClientEvent:Connect(function(mountModel, animState)
	playAnimation(mountModel, animState)
end)

print("[LocalScriptMountAnimation] Script finished setup...")

