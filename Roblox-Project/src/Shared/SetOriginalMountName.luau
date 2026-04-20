-- Utility to set and get the original mount name for a spawned mount
local module = {}

function module.SetOriginalMountName(mountInstance, originalName)
    if mountInstance then
        mountInstance:SetAttribute("OriginalMountName", originalName)
    end
end

function module.GetOriginalMountName(mountInstance)
    if mountInstance then
        return mountInstance:GetAttribute("OriginalMountName")
    end
    return nil
end

return module

