local _, ns = ...
if ns.ClassToken ~= "SHAMAN" then return end

-- One-time fixes of the Shaman's saved presets after layout changes (called from ns.GetSavedBarPreset).
-- Each step sets a flag on the character's preset table so it runs once.
local function UpdateLevel52Presets(character)
    if character._level52 or not character.Enhancement or not character.Restoration then return end
    local enh, resto = character.Enhancement, character.Restoration
    local function Move(slots, from, to, expected)
        if slots[from] == expected and (not slots[to] or slots[to] == "") then
            slots[to], slots[from] = slots[from], ""
        end
    end
    if enh[63] == "spell|10586|spell|" and enh[65] == "spell|8161|spell|"
        and (not enh[54] or enh[54] == "") then
        enh[54], enh[65], enh[63] = enh[65], enh[63], ""
    end
    Move(enh, 3, 25, "spell|6365|spell|")
    if enh[3] == "" and enh[5] == "spell|10392|spell|" then
        enh[3], enh[5] = enh[5], "spell|930|spell|"
        if enh[6] == enh[5] then enh[6] = "" end
    end
    if enh[49] == "spell|930|spell|" and enh[5] == enh[49] then enh[49] = "" end
    if enh[42] == "spell|6377|spell|" and enh[42] == enh[60] then enh[42] = "" end
    Move(enh, 69, 56, "spell|1238640|spell|")
    Move(enh, 57, 59, "item|274641||")
    if enh[58] == "item|276895||" and enh[72] == enh[58] then enh[58] = "" end
    Move(resto, 40, 50, "spell|408344|spell|")
    Move(resto, 39, 40, "macro|2870|spell|cd")
    Move(resto, 38, 39, "macro|526|spell|gg")
    if (not resto[44] or resto[44] == "") and enh[44] == "macro|43|item|EUI Best Heal" then
        resto[44] = enh[44]
    end
    for _, slots in ipairs({ enh, resto }) do
        for slot, id in pairs({ [26] = 8143, [27] = 8166, [58] = 8170, [69] = 8177, [31] = 66843, [32] = 66844, [68] = 6392, [49] = 8835 }) do
            if not slots[slot] or slots[slot] == "" then slots[slot] = "spell|" .. id .. "|spell|" end
        end
    end
    if not enh[61] or enh[61] == "" then enh[61] = "spell|425336|spell|" end
    character._level52 = true
end

local function UpdateUtilityBar(preset)
    if not preset then return end
    local function Put(slot, action)
        if not preset[slot] or preset[slot] == "" then preset[slot] = action end
        return preset[slot] == action
    end
    local function Move(from, to, action)
        if preset[from] == action and Put(to, action) then preset[from] = "" end
    end
    Move(28, 145, "macro|131|spell|wb")
    Move(29, 146, "macro|546|spell|ww")
    Move(31, 147, "spell|66843|spell|")
    Move(32, 148, "spell|66844|spell|")
    Move(68, 149, "spell|6392|spell|")
    Move(49, 150, "spell|8835|spell|")
    Move(48, 155, "spell|16315|spell|")
    Put(147, "spell|66843|spell|")
    Put(148, "spell|66844|spell|")
    Put(151, "spell|10537|spell|")
    Put(152, "spell|10478|spell|")
    Put(153, "spell|20776|spell|")
    Put(154, "spell|10600|spell|")
    Put(156, "spell|10526|spell|")
    Put(71, "spell|20549|spell|")
end

-- what an action is, for "is it still somewhere on the bars": spell name, else macro label, else the action
local function PresenceKey(action)
    if not action or action == "" then return end
    local kind, id, subtype, text = action:match("^([^|]+)|([^|]*)|([^|]*)|(.*)$")
    local spellID = (kind == "spell" or subtype == "spell") and tonumber(id)
    local spell = spellID and C_Spell.GetSpellName(spellID)
    return spell or (kind == "macro" and text ~= "" and text) or action
end

-- Layout 6 (one structure for all specs):
-- shared + plan slots overwrite the saved preset, old keys are emptied, anything displaced that is no
-- longer on the bars is parked on Bar 7, then Bar 6, and Bar 6/7 copies of something now on a key go.
local function UpdateLayout(preset, spec)
    local plan = ns.BarPlans[spec]
    local new, touched = {}, {}
    for slot, action in pairs(preset) do new[slot] = action end
    local function Set(slot, action)
        new[slot] = action
        touched[#touched+1] = slot
    end
    for _, entries in ipairs({ ns.BarShared, plan }) do
        for slot, entry in pairs(entries) do
            if not entry[3] then
                Set(slot, entry[1] == 0 and ("macro|1||" .. entry[4])
                    or entry[4] and ("macro|" .. entry[1] .. "|spell|" .. entry[4])
                    or ("spell|" .. entry[1] .. "|spell|"))
            end
        end
    end
    for _, slot in ipairs(ns.LayoutClear[spec]) do
        if not plan[slot] and not ns.BarShared[slot] then Set(slot, "") end
    end
    local present = {}
    for _, action in pairs(new) do
        local key = PresenceKey(action)
        if key then present[key] = true end
    end
    table.sort(touched)
    local parked, removed = {}, {}
    for _, slot in ipairs(touched) do
        local old = preset[slot]
        local key = PresenceKey(old)
        if key and not present[key] then
            present[key] = true
            local spot
            for s = 157, 168 do if not spot and (not new[s] or new[s] == "") then spot = s end end
            for s = 145, 156 do if not spot and (not new[s] or new[s] == "") then spot = s end end
            local itemID = tonumber(old:match("^item|(%d+)|"))
            local label = itemID and (C_Item.GetItemNameByID(itemID) or ("item " .. itemID)) or key
            if spot then
                new[spot] = ns.NormalizeBarAction(old) or old
                parked[#parked+1] = label
            else
                print("Shaman bars: " .. spec .. ": no free Bar 6/7 slot for " .. label .. "; it left the bars.")
            end
        end
    end
    local onKeys = {}
    for slot = 1, 72 do
        local key = PresenceKey(new[slot])
        if key then onKeys[key] = true end
    end
    for slot = 145, 168 do
        local key = PresenceKey(new[slot])
        if key and onKeys[key] then
            new[slot] = ""
            removed[#removed+1] = key
        end
    end
    for slot, action in pairs(new) do preset[slot] = action end
    -- layout 5 pinned rank 1 on plain spell keys; the rank variants are macros now
    local ranks = EllesmereUIDB._shamanSpellRanks
    local pins = ranks and ranks[UnitGUID("player")] and ranks[UnitGUID("player")][spec]
    for slot, id in pairs(pins or {}) do
        if id == 8056 or id == 1064 then pins[slot] = nil end
    end
    if #parked > 0 then
        print("Shaman bars: " .. spec .. " preset updated; moved to Bar 7/6: " .. table.concat(parked, ", ") .. ".")
    end
    if #removed > 0 then
        print("Shaman bars: " .. spec .. ": removed Bar 6/7 copies of keys: " .. table.concat(removed, ", ") .. ".")
    end
end

function ns.MigratePresets(character, validSpecs)
    if character and UnitGUID("player") == "Player-6949-002D036A" then
        UpdateLevel52Presets(character)
        if not character._utilityBar6 then
            UpdateUtilityBar(character.Enhancement)
            UpdateUtilityBar(character.Restoration)
            character._utilityBar6 = true
        end
        if not character._manaPotionShortcut then
            for _, presetSpec in ipairs({ "Enhancement", "Restoration" }) do
                local preset = character[presetSpec]
                if preset and (not preset[45] or preset[45] == "") then
                    preset[45] = "macro|1|item|EUI Best Mana"
                end
            end
            character._manaPotionShortcut = true
        end
    end
    -- one-time: the Elemental plan (with addon macros) overwrites its slots in a saved Elemental preset
    local elemental = character and character.Elemental
    if elemental and not character._elementalPlan4 then
        for slot, entry in pairs(ns.BarPlans.Elemental) do
            elemental[slot] = entry[1] == 0 and ("macro|1||" .. entry[4])
                or entry[4] and ("macro|" .. entry[1] .. "|spell|" .. entry[4])
                or ("spell|" .. entry[1] .. "|spell|")
        end
        -- totems moved next to Fire Nova: clear their old Alt+Q / Alt+E keys
        -- Frost Shock moved from Ctrl+E to E; Tremor, Poison Cleansing and Grounding moved to V, Shift+V, Mouse 5
        for slot, action in pairs({ [31] = "spell|10438|spell|", [32] = "spell|10587|spell|",
            [51] = "spell|10472|spell|", [26] = "spell|8143|spell|", [27] = "spell|8166|spell|",
            [69] = "spell|8177|spell|" }) do
            if elemental[slot] == action then elemental[slot] = "" end
        end
        character._elementalPlan4 = true
    end
    if elemental and elemental[53] == "spell|408510|spell|" then elemental[53] = "spell|10432|spell|" end
    -- best drink on Alt+1 (slot 47) in every saved preset, if that key is free
    if character and not character._drinkShortcut then
        for _, presetSpec in ipairs({ "Elemental", "Enhancement", "Restoration" }) do
            local preset = character[presetSpec]
            if preset and (not preset[47] or preset[47] == "") then preset[47] = "macro|1|item|EUI Best Drink" end
        end
        character._drinkShortcut = true
    end
    -- on-use trinkets on Shift+1 / Shift+2 (slots 42 / 43) in every saved preset, if those keys are free
    if character and not character._trinketShortcuts then
        for _, presetSpec in ipairs({ "Elemental", "Enhancement", "Restoration" }) do
            local preset = character[presetSpec]
            if preset then
                if not preset[42] or preset[42] == "" then preset[42] = "macro|1|item|EUI Trinket 1" end
                if not preset[43] or preset[43] == "" then preset[43] = "macro|1|item|EUI Trinket 2" end
            end
        end
        character._trinketShortcuts = true
    end
    -- Restoration had a spell on Alt+1: move it to a free Bar 6 / 7 slot and take the key for the drink
    local restoration = character and character.Restoration
    if restoration and not character._restoDrink then
        local old = restoration[47]
        if old and old ~= "" and old ~= "macro|1|item|EUI Best Drink" then
            local spot
            for s = 145, 168 do if not spot and (not restoration[s] or restoration[s] == "") then spot = s end end
            if spot then restoration[spot] = old end
        end
        restoration[47] = "macro|1|item|EUI Best Drink"
        character._restoDrink = true
    end
    -- rank 2 Lightning Bolt on E for Clearcasting; Frost Shock moved to Shift+E
    if elemental and not character._elementalLBFish2 then
        elemental[2] = "macro|15208|spell|EUI LB Fish"
        elemental[62] = "macro|10473|spell|EUI Frost Shock"
        character._elementalLBFish2 = true
    end
    -- Q and F are plain spells again (no /stopcasting); F glows on Clearcasting instead
    if elemental and not character._elementalPlainCasts then
        if elemental[1] == "macro|15208|spell|EUI Bolt Max" then elemental[1] = "spell|15208|spell|" end
        if elemental[5] == "macro|10605|spell|EUI Chain Max" then elemental[5] = "spell|10605|spell|" end
        character._elementalPlainCasts = true
    end
    if elemental and not character._elementalFocusMacro then
        elemental[12] = "macro|1||EUI Focus" -- Mouse 4
        character._elementalFocusMacro = true
    end
    if character and not character._layout6 then
        for presetSpec in pairs(validSpecs) do
            if character[presetSpec] then UpdateLayout(character[presetSpec], presetSpec) end
        end
        character._layout6 = true
    end
    -- Restoration key 2 held a copy of R (Lesser Healing Wave)
    local resto = character and character.Restoration
    if resto and not character._restoKey2 then
        if resto[38] == "macro|10468|spell|EUI Lesser Heal" then resto[38] = "" end
        character._restoKey2 = true
    end
    if character and not character._mountMacro then
        for presetSpec in pairs(validSpecs) do
            local preset = character[presetSpec]
            if preset and (not preset[60] or preset[60] == "") then preset[60] = "macro|1||EUI Shaman Mount" end
        end
        character._mountMacro = true
    end
    -- the mount key moved to the shaman's own character macro
    if character and not character._shamanMountMacro then
        for presetSpec in pairs(validSpecs) do
            local preset = character[presetSpec]
            if preset and preset[60] == "macro|1||EUI Mount" then preset[60] = "macro|1||EUI Shaman Mount" end
        end
        character._shamanMountMacro = true
    end
end
