-- ReplicatedStorage/MountAttachmentHelper
-- Utility to setup Attachments and AlignPosition for mount following

local Workspace = game:GetService("Workspace")

local function ensureAttachment(part, name)
    local att = part:FindFirstChild(name)
    if not att then
        att = Instance.new("Attachment")
        att.Name = name
        att.Parent = part
    end
    return att
end

local function setupMountFollowConstraint(mountModel, ownerCharacter)
    local mountRoot = mountModel:FindFirstChild("Cube")
    local ownerRoot = ownerCharacter and ownerCharacter:FindFirstChild("HumanoidRootPart")
    if not mountRoot then
        warn("[MountAttachmentHelper] Mount RootPart not found for", mountModel.Name)
        return
    end
    if not ownerRoot then
        warn("[MountAttachmentHelper] Owner HumanoidRootPart not found for", ownerCharacter and ownerCharacter.Name or "nil")
        return
    end

    -- Attachments
    local mountAttachment = ensureAttachment(mountRoot, "MountFollowAttachment")
    local ownerAttachment = ensureAttachment(ownerRoot, "OwnerFollowAttachment")

    -- Store original vertical position (Y) of mount root ONLY ONCE
    local originalY = mountModel:GetAttribute("OriginalMountY")
    if originalY == nil then
        originalY = mountRoot.Position.Y
        print("[MountAttachmentHelper] Mount", mountModel.Name, "Cube Y value at setup:", originalY)
        mountModel:SetAttribute("OriginalMountY", originalY)
        print("[MountAttachmentHelper] Stored OriginalMountY attribute for", mountModel.Name, ":", originalY)
    else
        print("[MountAttachmentHelper] OriginalMountY already set for", mountModel.Name, ":", originalY)
    end

    -- AlignPosition
    local alignPos = mountRoot:FindFirstChild("MountAlignPosition")
    if not alignPos then
        alignPos = Instance.new("AlignPosition")
        alignPos.Name = "MountAlignPosition"
        alignPos.Parent = mountRoot
    end
    alignPos.Attachment0 = mountAttachment
    alignPos.Attachment1 = ownerAttachment
    alignPos.MaxForce = 50000
    alignPos.Responsiveness = 200 -- Increased for smoother, faster following
    alignPos.Mode = Enum.PositionAlignmentMode.TwoAttachment
    alignPos.RigidityEnabled = false

    -- AlignOrientation for keeping mount upright except vertical rotation
    local alignOri = mountRoot:FindFirstChild("MountAlignOrientation")
    if not alignOri then
        alignOri = Instance.new("AlignOrientation")
        alignOri.Name = "MountAlignOrientation"
        alignOri.Parent = mountRoot
    end
    alignOri.Attachment0 = mountAttachment
    alignOri.Attachment1 = nil
    alignOri.MaxTorque = 100000 -- Increased for faster orientation
    alignOri.Responsiveness = 200 -- Increased for smoother, faster rotation
    alignOri.Mode = Enum.OrientationAlignmentMode.OneAttachment
    alignOri.RigidityEnabled = true
    -- Only lock upright (Y axis), allow free rotation around Y
    alignOri.PrimaryAxis = Vector3.new(1, 0, 0)
    alignOri.SecondaryAxis = Vector3.new(0, 0, 0)

    -- Only one summary print for setup completion
    -- print("[MountAttachmentHelper] Setup complete for mount:", mountModel.Name)
    return {
        mountAttachment = mountAttachment,
        ownerAttachment = ownerAttachment,
        alignPos = alignPos,
        alignOri = alignOri,
        originalY = originalY,
    }
end

return {
    SetupMountFollowConstraint = setupMountFollowConstraint,
}

