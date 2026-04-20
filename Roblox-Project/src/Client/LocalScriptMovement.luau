-- StarterPlayerScripts/MountMovementClient
print("[LocalScriptMovement] Starting script...")

local UserInputService = game:GetService("UserInputService")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local MountMovementEvent = ReplicatedStorage:WaitForChild("MountMovementEvent")
local MountedEvent = ReplicatedStorage:WaitForChild("MountedEvent")

-- Table to track which keys are pressed
local keysPressed = {}

-- compute the movement vector relative to the current camera every frame.
local inputVector = Vector3.new(0, 0, 0)
-- use these for throttling remote calls.
local lastSentInput = Vector3.new(0, 0, 0)
local updateInterval = 0.03  -- Send update every 0.03 seconds, roughly 33 updates per second.
local lastSentTime = tick()

local isMounted = false  -- flag that will later set to true once mounted
local currentMountModel = nil  -- track which mount we're on

-- Listen for MountedEvent to update mounting state and mount model
MountedEvent.OnClientEvent:Connect(function(status, mountModel)
	isMounted = status  -- true when mounted; false when dismounted
	if status then
		currentMountModel = mountModel
		-- Optionally, immediately reset the keys/inputs
		keysPressed = {}
		lastSentInput = Vector3.new(0,0,0)
	else
		currentMountModel = nil
	end
end)

-- Update the keysPressed table on input events.
UserInputService.InputBegan:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local code = input.KeyCode
		if code == Enum.KeyCode.W or code == Enum.KeyCode.A or
			code == Enum.KeyCode.S or code == Enum.KeyCode.D then
			keysPressed[code] = true
		end
	end
end)

UserInputService.InputEnded:Connect(function(input, processed)
	if processed then return end
	if input.UserInputType == Enum.UserInputType.Keyboard then
		local code = input.KeyCode
		if code == Enum.KeyCode.W or code == Enum.KeyCode.A or
			code == Enum.KeyCode.S or code == Enum.KeyCode.D then
			keysPressed[code] = false
		end
	end
end)

local function updateInputVector()
	local camera = workspace.CurrentCamera
	if not camera then return end

	-- Get the camera's horizontal forward and right vectors.
	local forward = camera.CFrame.LookVector
	forward = Vector3.new(forward.X, 0, forward.Z).Unit
	local right = camera.CFrame.RightVector
	right = Vector3.new(right.X, 0, right.Z).Unit

	local vec = Vector3.new(0, 0, 0)
	if keysPressed[Enum.KeyCode.W] then
		vec = vec + forward
	end
	if keysPressed[Enum.KeyCode.S] then
		vec = vec - forward
	end
	if keysPressed[Enum.KeyCode.D] then
		vec = vec + right
	end
	if keysPressed[Enum.KeyCode.A] then
		vec = vec - right
	end
	if vec.Magnitude > 0 then
		return vec.Unit
	else
		return Vector3.new(0, 0, 0)
	end
end

-- Continuously update the movement vector every frame.
RunService.RenderStepped:Connect(function(dt)
	if not isMounted or not currentMountModel then
		return
	end

	if next(keysPressed) then  
		inputVector = updateInputVector()
		local timeNow = tick()
		local inputChanged = (inputVector - lastSentInput).Magnitude > 0.01
		if timeNow - lastSentTime >= updateInterval and inputChanged then
			MountMovementEvent:FireServer(currentMountModel, inputVector)
			lastSentInput = inputVector
			lastSentTime = timeNow
		end
	else
		if lastSentInput.Magnitude > 0 then
			MountMovementEvent:FireServer(currentMountModel, Vector3.new(0, 0, 0))
			lastSentInput = Vector3.new(0, 0, 0)
			lastSentTime = tick()
		end
	end
end)

print("[LocalScriptMovement] Script finished setup...")