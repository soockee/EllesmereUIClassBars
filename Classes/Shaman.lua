local _, ns = ...
if ns.ClassToken ~= "SHAMAN" then return end

-- One structure for all specs (layout 6). Fields: spell id, name, user mouseover macro wanted,
-- addon macro label (see addonMacros / accountMacros). Rank variants are their own named macros.
-- Keys: Q-G rotation · C interrupt · X purge · Shift+Q/E/R offensive cooldowns · 1-5 healing area
-- · Shift+1-5 defensives (yours) · Z column totem control · X column other Call sets · G column totems
-- dropped at your feet · V column + Mouse 5 counter totems · Shift+Mouse 4 shield · Bar 6/7 low frequency.
local shared = {
    [6] = { 10438, "Searing Totem" },               -- G: under Fire Nova, single-target combo
    [65] = { 10587, "Magma Totem" },                -- Shift+T: Fire Nova's key, AoE combo
    [66] = { 2484, "Earthbind Totem" },             -- Shift+G
    [54] = { 10463, "Healing Stream Totem" },       -- Ctrl+G
    [7] = { 66842, "Call of the Elements" },        -- Z: main set
    [67] = { 36936, "Totemic Recall" },             -- Shift+Z
    [55] = { 437009, "Totemic Call" },              -- Ctrl+Z
    [68] = { 66843, "Call of the Ancestors" },      -- Shift+X: other sets, same modifiers as the Z column
    [56] = { 66844, "Call of the Spirits" },        -- Ctrl+X
    [8] = { 8012, "Purge", false, "EUI Purge" },    -- X: mouseover, else target
    [9] = { 10414, "Earth Shock", false, "EUI Focus Shock" }, -- C: focus interrupt, rank 1
    [12] = { 0, "Set Focus", false, "EUI Focus" },  -- Mouse 4: focus mouseover, else target (for C)
    -- counter totems: they answer what the enemy does; buff totems come from the Call sets
    [10] = { 8143, "Tremor Totem" },                -- V: fear / sleep / charm
    [70] = { 8166, "Poison Cleansing Totem" },      -- Shift+V
    [58] = { 8170, "Disease Cleansing Totem" },     -- Ctrl+V
    [11] = { 8177, "Grounding Totem" },             -- Mouse 5: eat an enemy cast
    [57] = { 2645, "Ghost Wolf" },                  -- Ctrl+C
    -- own character macro: an account "EUI Mount" exists (shared with the hunter addon) and is never edited
    [60] = { 0, "Mount", false, "EUI Shaman Mount" }, -- Shift+Space and Ctrl+Mouse 4: random 100% mount
    -- healing area (mouseover, else friendly target, else you)
    [37] = { 25357, "Healing Wave", false, "EUI Heal Wave" },        -- 1
    [39] = { 526, "Cure Poison", false, "EUI Cure Poison" },         -- 3
    [40] = { 2870, "Cure Disease", false, "EUI Cure Disease" },      -- 4
    [41] = { 10623, "Chain Heal", false, "EUI Chain Heal" },         -- 5
    [145] = { 131, "Water Breathing", false, "EUI Water Breath" },   -- Bar 6
    [146] = { 546, "Water Walking", false, "EUI Water Walk" },       -- Bar 6
}
local plans = {
    Restoration = {
        [1] = { 25357, "Healing Wave", false, "EUI Heal Wave" },       -- Q: highest rank
        [2] = { 1239243, "Riptide", false, "EUI Riptide" },            -- E
        [3] = { 10468, "Lesser Healing Wave", false, "EUI Lesser Heal" }, -- R
        [4] = { 10623, "Chain Heal", false, "EUI Chain Heal" },        -- T: highest rank
        [5] = { 15208, "Lightning Bolt" },             -- F
        [64] = { 10605, "Chain Lightning" },           -- Shift+F
        -- shocks sit under Elemental's E / R, behind Ctrl
        [51] = { 10473, "Frost Shock", false, "EUI Frost Shock" },     -- Ctrl+E: rank 1 slow
        [52] = { 29228, "Flame Shock", false, "EUI Flame Shock" },     -- Ctrl+R
        -- healing area holds the cheap ranks; Q / T keep the highest
        [37] = { 25357, "Healing Wave", false, "EUI HW Rank 7" },      -- 1: half the heal for less mana
        [41] = { 10623, "Chain Heal", false, "EUI CH Rank 1" },        -- 5: cheapest group heal
        -- 2 stays empty: Lesser Healing Wave is already on R
        [61] = { 17354, "Mana Tide Totem" },           -- Shift+Q
        [62] = { 16188, "Nature's Swiftness" },        -- Shift+E
        [72] = { 408510, "Water Shield" },             -- Shift+Mouse 4
    },
    Enhancement = {
        [1] = { 17364, "Stormstrike" },                -- Q
        [2] = { 10473, "Frost Shock", false, "EUI Frost Shock" },      -- E: rank 1 slow / kite
        [3] = { 29228, "Flame Shock", false, "EUI Flame Shock" },      -- R: mouseover, else target
        [4] = { 408344, "Fire Nova" },                 -- T
        [5] = { 10605, "Chain Lightning" },            -- F
        [64] = { 15208, "Lightning Bolt" },            -- Shift+F
        [38] = { 10468, "Lesser Healing Wave", false, "EUI Lesser Heal" }, -- 2: healing area
        [61] = { 425336, "Rage of the Farseer", false, "EUI Enh Burst" }, -- Shift+Q: trinket + racial + Farseer
        [72] = { 10432, "Lightning Shield" },          -- Shift+Mouse 4
    },
    -- WoW Forever (Icy Veins / ConquestCapped, Nov 2026): ST Searing Totem > Flame Shock > Lightning Mastery
    -- > Chain Lightning (Clearcasting) > Lightning Bolt; AoE Magma Totem > Chain Lightning > Fire Nova.
    Elemental = {
        [1] = { 15208, "Lightning Bolt" },             -- Q: plain, spammable
        [2] = { 15208, "Lightning Bolt", false, "EUI LB Fish" },       -- E: rank 2 filler, fish for Clearcasting
        [62] = { 10473, "Frost Shock", false, "EUI Frost Shock" },     -- Shift+E: rank 1 slow / kite
        [3] = { 29228, "Flame Shock", false, "EUI Flame Shock" },      -- R: mouseover, else target
        [4] = { 408345, "Fire Nova" },                 -- T
        [5] = { 10605, "Chain Lightning" },            -- F: plain; glows on Clearcasting (ShamanGlow.lua)
        [38] = { 10468, "Lesser Healing Wave", false, "EUI Lesser Heal" }, -- 2: healing area
        [61] = { 16166, "Lightning Mastery", false, "EUI Burst" }, -- Shift+Q: trinket + racial + Lightning Mastery
        [72] = { 10432, "Lightning Shield" },          -- Shift+Mouse 4 (Water Shield is a Restoration talent)
    },
}
-- old keys the layout empties (single buff totems leave keys; moved spells leave their old key)
local layoutClear = {
    Elemental = { 25, 26, 27, 52, 53, 60, 64, 69, 147, 148 },
    Enhancement = { 25, 26, 27, 51, 52, 53, 60, 62, 69, 147, 148 },
    Restoration = { 25, 26, 27, 31, 32, 38, 53, 60, 69, 147, 148 }, -- 38: key 2 would copy R
}
ns.BarShared, ns.LayoutClear = shared, layoutClear
ns.BarPlans = plans

-- Buff/cleanse sets for Call of the Elements / Ancestors / Spirits. No fire totem: Searing and Magma are
-- dropped by hand, so an element missing from a set is cleared. Element order is read from the bar.
local totemSets = {
    Elemental = {
        { 10442, 10497, 10614 }, -- Elements (Z): Strength of Earth, Mana Spring, Windfury (melee group)
        { 10408, 10497, 10627 }, -- Ancestors (Shift+X): Stoneskin, Mana Spring, Grace of Air
        { 10442, 8166, 10614 },  -- Spirits (Ctrl+C): Strength of Earth, Poison Cleansing, Windfury (poison fights)
    },
}

-- Multicast actions 133-144: page 1-3 (one per Call spell), 4 positions per page, one element each.
function ns.ApplyTotemSets(spec)
    local sets = totemSets[spec]
    if not sets or not SetMultiCastSpell or not GetMultiCastTotemSpells or InCombatLockdown() then return end
    local element = {}
    for e = 1, 4 do
        for _, id in ipairs({ GetMultiCastTotemSpells(e) }) do
            local name = C_Spell.GetSpellName(id)
            if name then element[name] = e end
        end
    end
    local position, used, missing = {}, {}, {}
    for action = 133, 144 do
        local kind, id = GetActionInfo(action)
        local e = kind == "spell" and id and element[C_Spell.GetSpellName(id) or ""]
        if e then position[(action - 133) % 4 + 1] = e end
    end
    for p = 1, 4 do
        if position[p] then used[position[p]] = true else missing[#missing+1] = p end
    end
    if #missing == 1 then
        for e = 1, 4 do if not used[e] then position[missing[1]] = e end end
    end
    local learned = ns.LearnedBarRanks(ns.KnownBarSpells())
    local changed, problems, report = 0, {}, {}
    local mapped = {}
    for p = 1, 4 do if position[p] then mapped[position[p]] = true end end
    local calls = { 66842, 66843, 66844 }
    for page, totems in ipairs(sets) do
        local byElement = {}
        for _, want in ipairs(totems) do
            local name = C_Spell.GetSpellName(want)
            local e, best = name and element[name], name and learned[name]
            if not best then
                problems[#problems+1] = (name or tostring(want)) .. " is not learned"
            elseif not (e and mapped[e]) then
                problems[#problems+1] = name .. ": its element's spot is unknown"
                    .. " (put any totem of that element into Call of the Elements once)"
            else
                byElement[e] = best.id
            end
        end
        local names = {}
        for p = 1, 4 do
            if position[p] then
                local action = 132 + (page - 1) * 4 + p
                local id = byElement[position[p]] or 0 -- 0 clears the element
                local current = select(2, GetActionInfo(action)) or 0
                if current ~= id then
                    pcall(SetMultiCastSpell, action, id)
                    if id == 0 and select(2, GetActionInfo(action)) then pcall(SetMultiCastSpell, action) end
                end
                -- read back what the game actually holds now
                local now = select(2, GetActionInfo(action)) or 0
                if now ~= current then changed = changed + 1 end
                if now ~= id then
                    problems[#problems+1] = (C_Spell.GetSpellName(calls[page]) or ("set " .. page)) .. ": WoW kept "
                        .. (now == 0 and "an empty spot" or (C_Spell.GetSpellName(now) or now))
                        .. (id == 0 and " (should be empty)" or (" instead of " .. (C_Spell.GetSpellName(id) or id)))
                end
                names[#names+1] = now ~= 0 and (C_Spell.GetSpellName(now) or tostring(now)) or "-"
            end
        end
        report[#report+1] = (C_Spell.GetSpellName(calls[page]) or ("Set " .. page)) .. ": " .. table.concat(names, ", ")
    end
    return changed, problems, report
end

-- /shamanbars totems: configure and print the totem bar on its own.
function ns.RunTotemCommand()
    local spec = ns.ActiveTree()
    if not totemSets[spec] then
        print("Shaman bars: totem sets are defined for Elemental only.")
        return
    end
    if not SetMultiCastSpell or not GetMultiCastTotemSpells then
        print("Shaman bars: this client has no totem bar API; set the totem bar by hand.")
        return
    end
    if InCombatLockdown() then
        print("Shaman bars: leave combat to configure the totem bar.")
        return
    end
    local changed, problems, report = ns.ApplyTotemSets(spec)
    print("Shaman bars: totem bar checked (" .. changed .. " spots changed).")
    for _, line in ipairs(report) do print("  " .. line) end
    for _, line in ipairs(problems) do print("  Problem: " .. line) end
end

-- Character macros created on apply; %s is the client's spell name.
local help = "#showtooltip %s\n/cast [@mouseover,help,nodead][help,nodead][@player] %s"
local addonMacros = {
    ["EUI Flame Shock"] = "#showtooltip %s\n/cast [@mouseover,harm,nodead][] %s",
    ["EUI Frost Shock"] = "#showtooltip %s(Rank 1)\n/cast [@mouseover,harm,nodead][] %s(Rank 1)",
    ["EUI LB Fish"] = "#showtooltip %s(Rank 2)\n/cast %s(Rank 2)",
    ["EUI Focus Shock"] ="#showtooltip %s(Rank 1)\n/cast [@focus,harm,nodead][] %s(Rank 1)",
    ["EUI HW Rank 7"] = "#showtooltip %s(Rank 7)\n/cast [@mouseover,help,nodead][help,nodead][@player] %s(Rank 7)",
    ["EUI CH Rank 1"] = "#showtooltip %s(Rank 1)\n/cast [@mouseover,help,nodead][help,nodead][@player] %s(Rank 1)",
    ["EUI Burst"] = "#showtooltip %s\n/use 13\n%s/cast %s",
    ["EUI Enh Burst"] = "#showtooltip %s\n/use 13\n%s/cast %s",
    -- no spell: plan entries with spell id 0 use it as is
    ["EUI Focus"] = "#showtooltip\n/focus [@mouseover,exists,nodead][]",
    -- random 100%-speed mount from mountNames (EUI_ShamanMount below); dismounts when mounted, leaves Ghost Wolf
    ["EUI Shaman Mount"] = C_MountJournal and C_MountJournal.SummonByID
        and "#showtooltip Great White Kodo\n/cancelform [form]\n/run EUI_ShamanMount()"
        or "#showtooltip Great White Kodo\n/cancelform [form]\n/dismount [mounted]\n"
            .. "/castrandom [nomounted] Cerulean Prideclaw, Great White Kodo, Veteran Adventurer's Loyal Companion",
}

-- The mount key only uses these (100% speed). Names as the mount journal shows them; case doesn't matter.
local mountNames = { "Cerulean Prideclaw", "Great White Kodo", "Veteran Adventurer's Loyal Companion" }
local reportedMissing
function EUI_ShamanMount()
    if IsMounted() then Dismount() return end
    local wanted, pool = {}, {}
    for _, name in ipairs(mountNames) do wanted[name:lower()] = name end
    for _, id in ipairs(C_MountJournal.GetMountIDs()) do
        local name, _, _, _, usable, _, _, _, _, _, collected = C_MountJournal.GetMountInfoByID(id)
        local key = name and name:lower()
        if key and wanted[key] then
            wanted[key] = nil
            if collected and usable then pool[#pool+1] = id end
        end
    end
    if not reportedMissing and next(wanted) then
        reportedMissing = true
        local names = {}
        for _, name in pairs(wanted) do names[#names+1] = name end
        print("Shaman bars: mount not found in your journal: " .. table.concat(names, ", ") .. ".")
    end
    if #pool > 0 then
        C_MountJournal.SummonByID(pool[math.random(#pool)])
    else
        print("Shaman bars: none of your listed mounts can be used here.")
    end
end
-- Account macros: mouseover, else friendly target, else yourself (Purge: else hostile target)
local accountMacros = {
    ["EUI Heal Wave"] = help, ["EUI Lesser Heal"] = help, ["EUI Chain Heal"] = help, ["EUI Riptide"] = help,
    ["EUI Cure Poison"] = help, ["EUI Cure Disease"] = help, ["EUI Water Breath"] = help, ["EUI Water Walk"] = help,
    ["EUI Purge"] = "#showtooltip %s\n/cast [@mouseover,harm,nodead][harm,nodead] %s",
}
local burstMacros = { ["EUI Burst"] = true, ["EUI Enh Burst"] = true }
local racials = { 20572, 33697, 33702, 20554, 26296, 26297 } -- Blood Fury / Berserking variants

-- low-frequency extras on unbound Bar 6; counter totems and Call sets are in the plans now
local utilities = {
    { 151, "Bar 6 / 7", "Fire Resistance Totem", { 10538, 10537, 8184 } },
    { 152, "Bar 6 / 8", "Frost Resistance Totem", { 10479, 10478, 8181 } },
    { 154, "Bar 6 / 10", "Nature Resistance Totem", { 10601, 10600, 10595 } },
    { 156, "Bar 6 / 12", "Flametongue Totem", { 16387, 10526, 8249, 8227 } },
}

-- the burst macros: trinket, any damage racial you have, then the spec's cooldown
function ns.MacroBody(label, spell, learned)
    if not burstMacros[label] then return end
    local extra = ""
    for _, id in ipairs(racials) do
        local racial = C_Spell.GetSpellName(id)
        if racial and learned[racial] and not extra:find(racial, 1, true) then
            extra = extra .. "/cast " .. racial .. "\n"
        end
    end
    return addonMacros[label]:format(spell, extra, spell)
end

ns.Specs = { "Restoration", "Enhancement", "Elemental" }
ns.AddonMacros, ns.AccountMacros = addonMacros, accountMacros
-- spell-less macros get a fixed icon: Great White Kodo, Hunter's Mark crosshair
ns.FixedIcons = { ["EUI Shaman Mount"] = 23247, ["EUI Focus"] = 1130 }
ns.Utilities = utilities
ns.UtilityHint = "Fill empty Bar 6 slots with resistance and Flametongue totems."
-- talent-only slots of each spec; parked from the bars in the other specs when not learned
ns.TalentSlots = { Restoration = { 2, 61, 62, 72 }, Enhancement = { 1, 61 }, Elemental = { 61 } }
ns.ClassCommands = { totems = ns.RunTotemCommand }
function ns.AfterApply(spec)
    if totemSets[spec] then ns.RunTotemCommand() end
end
ns.ItemOptions = { "EUI Best Heal", "EUI Best Mana", "EUI Best Drink", "EUI Trinket 1", "EUI Trinket 2" }
ns.Zones = {
    { "Core", { 0.50, 0.42, 0.74 }, { 1, 2, 3, 4, 5, 64, 51, 52 } },
    { "Totems", { 0.30, 0.62, 0.50 }, { 6, 65, 66, 54, 7, 67, 55, 68, 56, 10, 70, 58, 11 } },
    { "Healing", { 0.74, 0.40, 0.54 }, { 37, 38, 39, 40, 41 } },
    { "Cooldowns", { 0.82, 0.48, 0.30 }, { 61, 62, 63, 42, 43, 44, 45, 46 } },
    { "Utility", { 0.58, 0.55, 0.50 }, { 8, 9, 12, 72, 57, 60, 71, 50, 53, 47 } },
}
