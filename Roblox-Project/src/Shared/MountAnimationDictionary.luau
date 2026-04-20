-- ReplicatedStorage/MountAnimationDictionary
-- Centralized animation asset dictionary for mounts
-- IMPORTANT: The keys below MUST match the "OriginalMountName" attribute set on spawned mounts in Workspace.
-- For example, if SetOriginalMountName.SetOriginalMountName(mountClone, "foxmodel (Good)") is called,
-- then the key must be "foxmodel (Good)" (including spaces, capitalization, and parentheses).

local AnimationDictionary = {
	["foxmodel (Good)"] = {
		ride = "rbxassetid://125270456268415",
		idle = "rbxassetid://108327341327773",
		trot = "rbxassetid://121786622426403",
	},
	["feretrobloxgamemodelRIGGED"] = {
		ride = "rbxassetid://125270456268415",
		idle = "rbxassetid://72410253119647",
		trot = "rbxassetid://82659247965065",
	},
    -- Add more mount models here
    -- ["mountModelName"] = { idle = "...", trot = "...", ... }
    -- mountModelName MUST match the "OriginalMountName" attribute for spawned mounts
}

return AnimationDictionary

