-- StarterPlayerScripts/LocalScriptMount
-- Handles mounting for any mount model with a VehicleSeat, using animation dictionary

print("[LocalScriptMount] Starting script...")

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountEvent = ReplicatedStorage:WaitForChild("MountEvent")
local MountedEvent = ReplicatedStorage:WaitForChild("MountedEvent")
local AnimationDictionary = require(ReplicatedStorage:WaitForChild("MountAnimationDictionary"))
local PhysicsService = game:GetService("PhysicsService")
local Workspace = game:GetService("Workspace")

local Players = game:GetService("Players")
local player = Players.LocalPlayer
local character = player.Character or player.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")
local animator = humanoid:WaitForChild("Animator") or Instance.new("Animator", humanoid)

-- Cache riding animation tracks per mount model
local RidingAnimTracks = {}

-- Track currently mounted model
local currentMountedModel = nil
-- Track mounted state
local isMounted = false

-- Helper to get riding animation for a mount model
local function getRidingAnimTrack(mountModel)
	if not mountModel or not mountModel:IsA("Model") then return nil end
	local originalMountName = mountModel:GetAttribute("OriginalMountName")
	if not originalMountName then
		warn("[LocalScriptMount] No OriginalMountName attribute found for mount:", mountModel.Name)
		return nil
	end
	local animAssets = AnimationDictionary[originalMountName]
	if not animAssets or not animAssets["ride"] then
		warn("[LocalScriptMount] No riding animation found for mount:", originalMountName)
		return nil
	end

	-- Cache per mount
	if RidingAnimTracks[mountModel] then
		return RidingAnimTracks[mountModel]
	end

	local ridingAnim = Instance.new("Animation")
	ridingAnim.AnimationId = animAssets["ride"]
	ridingAnim.Name = "RidingAnim"
	ridingAnim.Parent = animator

	local ridingAnimTrack = animator:LoadAnimation(ridingAnim)
	ridingAnimTrack.Looped = true
	ridingAnimTrack.Priority = Enum.AnimationPriority.Movement

	-- Preload
	ridingAnimTrack:Play()
	ridingAnimTrack:Stop()

	RidingAnimTracks[mountModel] = ridingAnimTrack
	return ridingAnimTrack
end

-- Helper function to set collision group for all BaseParts in a model
local function SetCollisionGroupForModel(model, groupName)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then
			if part.CollisionGroup ~= groupName then
				part.CollisionGroup = groupName
			end
		end
	end
end

-- Diagnostic function to print parts with incorrect collision group
local function PrintIncorrectCollisionGroups(model, expectedGroup)
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.CollisionGroup ~= expectedGroup then
			print("[LocalScriptMount][DIAG] Part", part:GetFullName(), "has incorrect collision group:", part.CollisionGroup, "expected:", expectedGroup)
		end
	end
end

-- Function to reassign collision groups for all spawned mounts in Workspace
local function ReassignCollisionGroups()
	for _, mountModel in Workspace:GetChildren() do
		if mountModel:IsA("Model") and mountModel:GetAttribute("OriginalMountName") then
			SetCollisionGroupForModel(mountModel, "Mount")
			PrintIncorrectCollisionGroups(mountModel, "Mount")
		end
	end
end

-- Listen for mount state changes and play/stop riding animation accordingly
MountedEvent.OnClientEvent:Connect(function(mounted, mountModel)
	if mounted then
		print("[LocalScriptMount] Player is now mounted on", mountModel and mountModel.Name or "unknown")
		local ridingAnimTrack = getRidingAnimTrack(mountModel)
		if ridingAnimTrack then
			ridingAnimTrack:Play()
			print("[LocalScriptMount] Playing riding animation for", mountModel.Name)
		end
		currentMountedModel = mountModel
		isMounted = true
		-- Reassign collision groups when mounting
		ReassignCollisionGroups()
	else
		print("[LocalScriptMount] Player is dismounting.")
		-- Stop all riding animation tracks
		for _, ridingAnimTrack in RidingAnimTracks do
			if ridingAnimTrack.IsPlaying then
				ridingAnimTrack:Stop()
				print("[LocalScriptMount] Stopped riding animation.")
			end
		end
		currentMountedModel = nil
		isMounted = false
		-- Reassign collision groups when dismounting
		ReassignCollisionGroups()
	end
end)

-- Listen for mount being removed from Workspace (mount toggled off)
Workspace.ChildRemoved:Connect(function(child)
	if currentMountedModel and child == currentMountedModel then
		print("[LocalScriptMount] Mounted model was removed from Workspace, stopping riding animation.")
		local ridingAnimTrack = RidingAnimTracks[currentMountedModel]
		if ridingAnimTrack and ridingAnimTrack.IsPlaying then
			ridingAnimTrack:Stop()
			print("[LocalScriptMount] Stopped riding animation due to mount removal.")
		end
		currentMountedModel = nil
		isMounted = false
		-- Reset humanoid state
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
		humanoid.Sit = false
	end
end)

-- Initial assignment at script start
ReassignCollisionGroups()

print("[LocalScriptMount] Script finished setup...")

