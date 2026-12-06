local _, ns = ...
if not ns.ActiveTree then return end

-- Weapon targets per two-level bracket come from Classes/<Class>.lua (ns.WeaponLanes):
-- { lane name, inventory slot, { { bracket start level, item id, name, source }, ... } }.
if not ns.WeaponLanes then return end
local lanes = ns.WeaponLanes

local function Targets(list, level)
    local now, nextUp
    for _, entry in ipairs(list) do
        if entry[1] <= level then now = entry elseif not nextUp then nextUp = entry end
    end
    return now, nextUp
end

local function Owned(entry, slot)
    return GetInventoryItemID("player", slot) == entry[2] or C_Item.GetItemCount(entry[2], true) > 0
end

-- all: print every lane (command); otherwise only lanes whose target is new and not owned yet
function ns.PrintWeaponTargets(all)
    local level = UnitLevel("player")
    local db = EllesmereUIDB
    db[ns.Key("WeaponTargets")] = db[ns.Key("WeaponTargets")] or {}
    local guid = UnitGUID("player")
    local seen = db[ns.Key("WeaponTargets")][guid] or {}
    db[ns.Key("WeaponTargets")][guid] = seen
    local header
    for _, lane in ipairs(lanes) do
        local name, slot, list = lane[1], lane[2], lane[3]
        local now, nextUp = Targets(list, level)
        local fresh = now and seen[name] ~= now[2] and not Owned(now, slot)
        if all or fresh then
            if not header then
                print(ns.ClassTitle .. " weapons (level " .. level .. "):")
                header = true
            end
            if now then
                print("  " .. name .. ": " .. now[3] .. " - " .. now[4] .. (Owned(now, slot) and " (have it)" or ""))
            end
            if nextUp and all then print("    next at " .. nextUp[1] .. ": " .. nextUp[3] .. " - " .. nextUp[4]) end
        end
        if now then seen[name] = now[2] end
    end
end

local events = CreateFrame("Frame")
events:RegisterEvent("PLAYER_LEVEL_UP")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:SetScript("OnEvent", function(_, event)
    if event == "PLAYER_ENTERING_WORLD" then events:UnregisterEvent(event) end
    -- the new level is readable a moment after PLAYER_LEVEL_UP
    C_Timer.After(2, function() ns.PrintWeaponTargets(false) end)
end)
