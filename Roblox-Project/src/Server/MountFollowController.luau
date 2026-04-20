local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MountAttachmentHelper = require(ReplicatedStorage:WaitForChild("MountAttachmentHelper"))

print("[MountFollowController] Script started!") -- Confirm script is running

-- Settings
local FOLLOW_DISTANCE = 15 -- studs, mount will follow if farther than this
local STOP_BUFFER = 2 -- studs, minimum offset to keep from owner
local BEHIND_OFFSET = 8 -- studs, how far behind the player the mount should follow
local CHECK_INTERVAL = 0.05 -- seconds, reduced for smoother updates
local OWNER_WAIT_TIMEOUT = 2 -- seconds to wait for Owner attribute

-- Animation names (should match those in ReplicatedStorage.Animations or MountAnimationDictionary)
local TROT_ANIMATION_NAME = "trot"
local IDLE_ANIMATION_NAME = "idle"

-- Helper to get animation assetId from dictionary/module
local function getAnimationId(mountModel, animName)
    local mountType = mountModel:GetAttribute("OriginalMountName") or mountModel.Name
    local animDictModule = ReplicatedStorage:WaitForChild("MountAnimationDictionary")
    if animDictModule and animDictModule:IsA("ModuleScript") then
        local animDict = require(animDictModule)
        if animDict[mountType] and animDict[mountType][animName] then
            return animDict[mountType][animName]
        end
    end
    local animFolder = ReplicatedStorage:WaitForChild("Animations")
    if animFolder then
        local anim = animFolder:FindFirstChild(animName)
        if anim and anim:IsA("Animation") then
            return anim.AnimationId
        end
    end
    return nil
end

-- Helper to play animation on mount
local function playMountAnimation(mountModel, animName)
    local animController = mountModel:FindFirstChildWhichIsA("AnimationController", true)
    if not animController then return end
    local animator = animController:FindFirstChildWhichIsA("Animator")
    if not animator then return end

    for _, track in animator:GetPlayingAnimationTracks() do
        track:Stop()
    end

    local animId = getAnimationId(mountModel, animName)
    if animId then
        local animObj = Instance.new("Animation")
        animObj.AnimationId = animId
        local track = animator:LoadAnimation(animObj)
        track:Play()
    end
end

-- Helper to check if the mount is currently mounted
local function isMountMounted(mountModel)
    -- Try to find a seat in the mount
    local seat = nil
    for _, desc in mountModel:GetDescendants() do
        if desc:IsA("Seat") or desc:IsA("VehicleSeat") then
            seat = desc
            break
        end
    end
    if seat then
        if seat.Occupant then
            return true
        end
        if seat:FindFirstChild("SeatWeld") then
            return true
        end
    end
    return false
end

-- Main follow logic for a single mount using Attachments/AlignPosition
local function followMount(mountModel)
    local ownerUserId = mountModel:GetAttribute("Owner")
    local waited = 0
    while not ownerUserId and waited < OWNER_WAIT_TIMEOUT do
        task.wait(CHECK_INTERVAL)
        waited = waited + CHECK_INTERVAL
        ownerUserId = mountModel:GetAttribute("Owner")
    end
    if not ownerUserId then
        print("[MountFollowController] No owner attribute found for", mountModel.Name, "after waiting")
        return
    end
    local ownerPlayer = Players:GetPlayerByUserId(ownerUserId)
    if not ownerPlayer then
        print("[MountFollowController] No Player found for userId", ownerUserId)
        return
    end

    local lastState = nil -- "following" or "idle"

    while mountModel.Parent == Workspace do
        local character = ownerPlayer.Character
        local rootPart = mountModel:FindFirstChild("Cube")
        if character and rootPart then
            local charRoot = character:FindFirstChild("HumanoidRootPart")
            if charRoot then
                local mountPos = rootPart.Position

                -- Setup constraints if not already
                local constraintInfo = MountAttachmentHelper.SetupMountFollowConstraint(mountModel, character)

                if constraintInfo then
                    -- Always set constraint properties
                    constraintInfo.alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
                    constraintInfo.alignOri.PrimaryAxis = Vector3.new(1, 0, 0)
                    constraintInfo.alignOri.SecondaryAxis = Vector3.new(0, 0, 0)
                    constraintInfo.alignOri.Responsiveness = 200
                    constraintInfo.alignOri.MaxTorque = 100000
                    constraintInfo.alignOri.RigidityEnabled = true

                    -- Check if the mount is currently mounted
                    if isMountMounted(mountModel) then
                        -- If mounted, stop follow logic and disable both AlignPosition and AlignOrientation
                        if constraintInfo.alignPos.Enabled then
                            constraintInfo.alignPos.Enabled = false
                        end
                        if constraintInfo.alignOri.Enabled then
                            constraintInfo.alignOri.Enabled = false
                        end
                        if lastState ~= "idle" then
                            print("[MountFollowController]", mountModel.Name, "switching to IDLE state (mounted)")
                            playMountAnimation(mountModel, IDLE_ANIMATION_NAME)
                            lastState = "idle"
                        end
                        -- Clamp the mount's attachment position to a fixed offset from the follow target
                        if constraintInfo.mountAttachment and constraintInfo.ownerAttachment then
                            local lookVec = charRoot.CFrame.LookVector
                            local clampPos = charRoot.Position - lookVec * BEHIND_OFFSET
                            local originalY = mountModel:GetAttribute("OriginalMountY") or clampPos.Y
                            constraintInfo.mountAttachment.WorldPosition = Vector3.new(clampPos.X, originalY, clampPos.Z)
                        end
                        -- Wait until dismounted before resuming follow logic
                        repeat
                            task.wait(CHECK_INTERVAL)
                        until not isMountMounted(mountModel) or mountModel.Parent ~= Workspace
                        -- After dismount, resume follow logic
                        continue
                    else
                        -- When not mounted, enable AlignOrientation
                        if not constraintInfo.alignOri.Enabled then
                            constraintInfo.alignOri.Enabled = true
                        end
                    end

                    -- Normal follow logic when not mounted
                    local lookVec = charRoot.CFrame.LookVector
                    local targetPos = charRoot.Position - lookVec * BEHIND_OFFSET
                    local direction = (targetPos - mountPos)
                    local dist = direction.Magnitude

                    -- Always update orientation to face the player, even when idle
                    local mountY = rootPart.Position.Y
                    local mountPosFlat = Vector3.new(rootPart.Position.X, 0, rootPart.Position.Z)
                    local playerPosFlat = Vector3.new(charRoot.Position.X, 0, charRoot.Position.Z)
                    local lookAtDir = (playerPosFlat - mountPosFlat).Unit
                    if lookAtDir.Magnitude > 0 then
                        local lookAtCFrame = CFrame.new(rootPart.Position, Vector3.new(charRoot.Position.X, mountY, charRoot.Position.Z))
                        constraintInfo.alignOri.CFrame = lookAtCFrame
                    end

                    if dist > FOLLOW_DISTANCE then
                        -- Calculate the forward direction from mount to targetPos
                        local forwardDir = (targetPos - mountPos)
                        -- Only move if the mount is behind the player (dot product with lookVec > 0)
                        local toPlayerDir = (charRoot.Position - mountPos).Unit
                        local dot = toPlayerDir:Dot(lookVec)
                        if dot > 0 then
                            -- Enable AlignPosition for movement
                            if not constraintInfo.alignPos.Enabled then
                                constraintInfo.alignPos.Enabled = true
                            end

                            if lastState ~= "following" then
                                print("[MountFollowController]", mountModel.Name, "switching to FOLLOWING state")
                                playMountAnimation(mountModel, TROT_ANIMATION_NAME)
                                lastState = "following"
                            end
                        else
                            -- If the mount is not behind the player, do not move
                            if constraintInfo.alignPos.Enabled then
                                constraintInfo.alignPos.Enabled = false
                            end
                            if lastState ~= "idle" then
                                print("[MountFollowController]", mountModel.Name, "switching to IDLE state")
                                playMountAnimation(mountModel, IDLE_ANIMATION_NAME)
                                lastState = "idle"
                            end
                        end
                    else
                        -- Player is within trailing distance: disable AlignPosition, keep mount stationary
                        if constraintInfo.alignPos.Enabled then
                            constraintInfo.alignPos.Enabled = false
                        end

                        if lastState ~= "idle" then
                            print("[MountFollowController]", mountModel.Name, "switching to IDLE state")
                            playMountAnimation(mountModel, IDLE_ANIMATION_NAME)
                            lastState = "idle"
                        end

                        -- Clamp the mount's attachment position to a fixed offset from the follow target
                        if constraintInfo.mountAttachment and constraintInfo.ownerAttachment then
                            local offsetDir = lookVec
                            local clampPos = charRoot.Position - offsetDir * BEHIND_OFFSET
                            -- Use original Y position for vertical lock
                            local originalY = mountModel:GetAttribute("OriginalMountY") or clampPos.Y
                            constraintInfo.mountAttachment.WorldPosition = Vector3.new(clampPos.X, originalY, clampPos.Z)
                        end
                    end
                end
            end
        end
        task.wait(CHECK_INTERVAL)
    end
    print("[MountFollowController] Mount", mountModel.Name, "no longer in workspace, stopping follow logic")
end

Workspace.ChildAdded:Connect(function(child)
    if child:IsA("Model") then
        local ownerUserId = child:GetAttribute("Owner")
        local waited = 0
        while not ownerUserId and waited < OWNER_WAIT_TIMEOUT do
            task.wait(CHECK_INTERVAL)
            waited = waited + CHECK_INTERVAL
            ownerUserId = child:GetAttribute("Owner")
        end
        if ownerUserId then
            local ownerPlayer = Players:GetPlayerByUserId(ownerUserId)
            if ownerPlayer then
                task.spawn(function()
                    followMount(child)
                end)
            end
        end
    end
end)

