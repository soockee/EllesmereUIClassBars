local _, ns = ...
if not ns.ActiveTree then return end
-- Class data comes from Classes/<Class>.lua: ns.BarShared, ns.BarPlans, ns.LayoutClear, ns.Specs, ns.AddonMacros,
-- ns.AccountMacros, ns.FixedIcons, ns.Utilities, ns.BurstSpells or ns.MacroBody, ns.TalentSlots, ns.ClassCommands.
-- Unlearned spells stay empty and are placed when trained (FillNewSpells in Transfer.lua).
local shared, plans = ns.BarShared, ns.BarPlans
local addonMacros, accountMacros = ns.AddonMacros or {}, ns.AccountMacros or {}
local fixedIcons, burstSpells = ns.FixedIcons or {}, ns.BurstSpells
local undoPreset, lastPreset = {}

function ns.IsAddonMacro(label) return addonMacros[label] ~= nil or accountMacros[label] ~= nil end

function ns.EnsureAddonMacro(label, spell, learned)
    if ns.ItemMacroLabel and ns.ItemMacroLabel(label) then return ns.EnsureItemMacro(label) end
    local index = GetMacroIndexByName(label)
    if InCombatLockdown() then return index and index > 0 and index or nil end
    local account = accountMacros[label] ~= nil
    local body = ns.MacroBody and ns.MacroBody(label, spell, learned) -- class-built bodies (e.g. the Shaman bursts)
    if body then
        -- done
    elseif label == "EUI Burst" and burstSpells then
        local lines = { "#showtooltip", "/use 13" }
        for _, id in ipairs(burstSpells) do
            local name = C_Spell.GetSpellName(id)
            local line = name and "/cast " .. name
            if line and learned[name] and not tContains(lines, line) then lines[#lines+1] = line end
        end
        body = table.concat(lines, "\n")
    else
        body = (addonMacros[label] or accountMacros[label]):format(spell, spell)
    end
    local fixed = fixedIcons[label] and C_Spell.GetSpellTexture(fixedIcons[label])
    local icon = fixed or 134400 -- 134400 = dynamic "?" icon
    if index and index > 0 then
        -- keep our macros current; other account macros are never touched
        local _, _, old = GetMacroInfo(index)
        if (account or index > (GetNumMacros())) and old and strtrim(old) ~= body then
            local ok, edited = pcall(EditMacro, index, nil, fixed or nil, body)
            if ok and edited then return edited end
        end
        return index
    end
    local ok, created = pcall(CreateMacro, label, icon, body, not account)
    if ok and created and created > 0 then return created end
    print(ns.ClassTitle .. " bars: could not create macro " .. label .. " (macro slots full?).")
end

local function ReadSlot(slot)
    local kind, id, subtype = GetActionInfo(slot)
    if not kind then return "" end
    return table.concat({ kind, tostring(id or ""), subtype or "", GetActionText(slot) or "" }, "|")
end

ns.ReadBarSlot = ReadSlot

local function Move(from, to)
    if GetCursorInfo() or ReadSlot(from) == "" or ReadSlot(to) ~= "" then return false end
    PickupAction(from)
    if not GetCursorInfo() then return false end
    PlaceAction(to)
    if not GetCursorInfo() then return true end
    PlaceAction(from)
    return false
end

ns.MoveBarAction = Move

-- Bar 6 extras live in the shared plan; the utility commands are kept for the panel
local utilities = ns.Utilities or {}

local function Report(message)
    ns.BarFeedback = ns.BarFeedback or message
    print(message)
end

function ns.KnownBarSpells()
    local book, bank = C_SpellBook, Enum.SpellBookSpellBank.Player
    local known = {}
    for i = 1, book.GetNumSpellBookSkillLines() do
        local line = book.GetSpellBookSkillLineInfo(i)
        if line and not line.shouldHide and (not line.offSpecID or line.offSpecID == 0) then
            local offset = line.itemIndexOffset or 0
            for index = offset + 1, offset + (line.numSpellBookItems or 0) do
                local kind, actionID, spellID = book.GetSpellBookItemType(index, bank)
                local id = spellID or actionID
                if id and kind == Enum.SpellBookItemType.Spell then known[id] = index end
            end
        end
    end

    return known, bank
end

local function ApplyUtilities(spec, remove)
    local db = EllesmereUIDB
    db[ns.Key("UtilitySlots")] = db[ns.Key("UtilitySlots")] or {}
    local key = UnitGUID("player") .. ":" .. spec
    local added = db[ns.Key("UtilitySlots")][key] or {}
    db[ns.Key("UtilitySlots")][key] = added

    if remove then
        for slot, action in pairs(added) do
            if ReadSlot(slot) == action then
                PickupAction(slot)
                if GetCursorInfo() then ClearCursor() end
            end
            if ReadSlot(slot) ~= action then added[slot] = nil end
        end
        Report(ns.ClassTitle .. " bars: cleared the utility shortcuts this addon added.")
        return
    end

    local known, bank = ns.KnownBarSpells()
    local book = C_SpellBook

    local count, refused, missing, occupied = 0, 0, {}, {}
    for _, entry in ipairs(utilities) do
        local slot, keyName, name, ranks, onlySpec = unpack(entry)
        if not onlySpec or onlySpec == spec then
            local best
            for _, id in ipairs(ranks) do
                if known[id] then best = id; break end
            end
            local kind, existing = GetActionInfo(slot)
            if kind then
                local same
                for _, id in ipairs(ranks) do
                    if kind == "spell" and existing == id then same = true; break end
                end
                if not same then occupied[#occupied+1] = keyName end
            elseif best then
                book.PickupSpellBookItem(known[best], bank)
                if GetCursorInfo() then PlaceAction(slot) end
                if GetCursorInfo() then ClearCursor() end
                local placed, id = GetActionInfo(slot)
                if placed == "spell" and id == best then
                    added[slot] = ReadSlot(slot)
                    count = count + 1
                else
                    refused = refused + 1
                    print(ns.ClassTitle .. " bars: WoW could not place " .. name .. ".")
                end
            else
                missing[#missing+1] = name
            end
        end
    end
    local message = "Added " .. count .. " utility shortcuts."
    if #occupied > 0 then message = message .. " Occupied: " .. table.concat(occupied, ", ") .. "." end
    if #missing > 0 then message = message .. " Unlearned: " .. #missing .. "." end
    if refused > 0 then message = message .. " Placement failed: " .. refused .. "." end
    Report(message)
    if #occupied > 0 then print("Kept occupied shortcuts: " .. table.concat(occupied, ", ")) end
    if #missing > 0 then print("Unavailable in this spellbook: " .. table.concat(missing, ", ")) end
end

function ns.BarSpellRank(id, index, bank)
    local subtext = C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id)
    local rank = tonumber(subtext and subtext:match("%d+"))
    if not rank and index and C_SpellBook and C_SpellBook.GetSpellBookItemName then
        local _, bookSubtext = C_SpellBook.GetSpellBookItemName(index, bank)
        rank = tonumber(bookSubtext and bookSubtext:match("%d+"))
    end
    return rank or 0
end

function ns.LearnedBarRanks(known, bank)
    local ranks = {}
    for id, index in pairs(known) do
        local name = C_Spell.GetSpellName(id)
        if name then
            local rank = ns.BarSpellRank(id, index, bank)
            local best = ranks[name]
            if not best or rank > best.rank or (rank == best.rank and index > best.index) then
                ranks[name] = { id = id, index = index, rank = rank }
            end
        end
    end
    return ranks
end

function ns.MouseoverBarMacros()
    local macros, byLabel, indices = {}, {}, {}
    if not GetNumMacros or not GetMacroInfo then return macros, byLabel, indices end
    local global, personal = GetNumMacros()
    local function Scan(first, last)
        for index = first, last do
            local label, _, body = GetMacroInfo(index)
            if label then indices[label] = indices[label] == nil and index or false end
            for line in (body or ""):gmatch("[^\r\n]+") do
                if line:find("@mouseover", 1, true) then
                    local spell = line:match("^%s*/cast%s+(.+)")
                    if spell then
                        spell = strtrim((spell:gsub("%b[]", "")))
                        local previous = byLabel[label]
                        byLabel[label] = previous == nil and spell or (previous == spell and spell or false)
                        if not macros[spell] then
                            local firstResult, _, spellID
                            if GetMacroSpell then firstResult, _, spellID = GetMacroSpell(index) end
                            macros[spell] = { label = label, index = index, id = tonumber(spellID) or tonumber(firstResult) }
                        end
                    end
                end
            end
        end
    end
    local firstPersonal = (MAX_ACCOUNT_MACROS or 120) + 1
    Scan(firstPersonal, firstPersonal + personal - 1)
    Scan(1, global)
    return macros, byLabel, indices
end

local function ResolvePreset(spec, checkLearned)
    local slots, unavailable, pickup, learned, macroLabels = {}, {}, {}
    local macros
    if checkLearned then
        learned = ns.LearnedBarRanks(ns.KnownBarSpells())
        macros, macroLabels = ns.MouseoverBarMacros()
    end
    local function Resolve(entries)
        for slot, entry in pairs(entries) do
            local id, fallbackName, mouseover, own = unpack(entry)
            local name = id ~= 0 and C_Spell.GetSpellName(id) or fallbackName
            local spell = learned and learned[name]
            local macro = mouseover and macros and macros[name]
            local ownIndex = own and GetMacroIndexByName(own)
            if own and id == 0 then
                -- spell-less addon macro (e.g. EUI Focus)
                -- item macros (potion, bandage, drink) use the engine's normalized item signature
                local action = "macro|1|" .. (ns.ItemMacroLabel and ns.ItemMacroLabel(own) and "item" or "") .. "|" .. own
                slots[slot] = action
                if ownIndex and ownIndex > 0 then
                    pickup[action] = { index = ownIndex, label = own, any = true }
                elseif checkLearned then
                    unavailable[slot] = "Macro missing"
                end
            elseif checkLearned and not spell then
                unavailable[slot] = "Unlearned"
            elseif checkLearned and mouseover and not macro then
                unavailable[slot] = "Needs a mouseover macro"
            end
            if own and id == 0 then
                -- handled above
            elseif ownIndex and ownIndex > 0 and spell then
                local action = "macro|" .. spell.id .. "|spell|" .. own
                slots[slot] = action
                pickup[action] = { index = ownIndex, spell = name, label = own, any = true }
            elseif macro and spell then
                local spellID = macro.id or spell.id
                local action = "macro|" .. spellID .. "|spell|" .. macro.label
                slots[slot] = action
                pickup[action] = { index = macro.index, spell = name, label = macro.label }
            else
                slots[slot] = "spell|" .. (spell and spell.id or id) .. "|spell|" .. name
            end
        end
    end
    Resolve(shared)
    Resolve(plans[spec])
    return slots, unavailable, pickup, learned, macroLabels
end

function ns.GetBarPreview(spec)
    if not plans[spec] then return end
    local saved = ns.GetSavedBarPreset(spec)
    local active = ns.ActiveTree()
    if saved then
        if InCombatLockdown() or (active and active ~= spec) then return saved end
        local highest = ns.LearnedBarRanks(ns.KnownBarSpells())
        local preview = {}
        for slot, action in pairs(saved) do
            local id = tonumber(action:match("^spell|(%d+)|"))
            local resolved = id and ns.ResolveSavedSpellRank(spec, slot, id, highest)
            preview[slot] = resolved and ("spell|" .. resolved .. "|spell|") or action
        end
        return preview
    end
    local slots, planned = ResolvePreset(spec, not InCombatLockdown() and (not active or spec == active))
    for _, entry in ipairs(utilities) do
        local slot, _, name, ranks = unpack(entry)
        if not slots[slot] then
            planned[slot] = "Utility • added if learned and the slot is empty"
            slots[slot] = "spell|" .. ranks[1] .. "|spell|" .. name
        end
    end
    return slots, planned
end

local function ApplyPreset(spec)
    -- create addon macros first: creating one can renumber the others
    local learnedNow = ns.LearnedBarRanks(ns.KnownBarSpells())
    for _, entries in ipairs({ shared, plans[spec] }) do
        for _, entry in pairs(entries) do
            local name = entry[1] ~= 0 and C_Spell.GetSpellName(entry[1]) or entry[2]
            if entry[4] and (entry[1] == 0 or learnedNow[name]) then ns.EnsureAddonMacro(entry[4], name, learnedNow) end
        end
    end
    local slots, unavailable, pickup, learned, macroLabels = ResolvePreset(spec, true)
    local skip = {}
    for slot, reason in pairs(unavailable) do
        local name = slots[slot]:match("^spell|%d+|spell|(.*)$") or slots[slot]:match("([^|]*)$")
        skip[#skip+1] = name .. " (" .. reason .. ")"
        slots[slot] = nil
    end

    -- talent-only slots of each other spec (ns.TalentSlots): parked from the bars when not learned
    local park
    if ns.TalentSlots then
        local offSpec = {}
        for other, list in pairs(ns.TalentSlots) do
            if other ~= spec then
                for _, slot in ipairs(list) do
                    local entry = plans[other][slot]
                    local name = C_Spell.GetSpellName(entry[1]) or entry[2]
                    offSpec[name] = not learned[name]
                end
            end
        end
        park = {}
        for slot = 1, 72 do
            local kind, id, subtype = GetActionInfo(slot)
            local name
            if kind == "spell" or (kind == "macro" and subtype == "spell") then
                name = id and C_Spell.GetSpellName(id)
            elseif kind == "macro" then
                name = macroLabels[GetActionText(slot)]
            end
            if name and offSpec[name] then park[slot] = true end
        end
    end
    local applied, message, undo = ns.ApplyBarLayout(slots, spec, pickup, park)
    if undo then
        undoPreset[spec], lastPreset = undo, spec
    end
    if #skip > 0 then
        table.sort(skip)
        print("Not placed (unlearned spells fill in when trained): " .. table.concat(skip, ", "))
        message = message .. " Unavailable preset spells: " .. #skip .. "."
    end
    Report(message)
    return applied
end

-- /classbars, plus the old per-class command (/shamanbars, /hunterbars, /roguebars)
SLASH_EUICLASSBARS1 = "/classbars"
SLASH_EUICLASSBARS2 = "/" .. ns.ClassTitle:lower() .. "bars"
function ns.RunBarCommand(msg, selectedPreset)
    ns.BarFeedback = nil
    local mode = strtrim(msg):lower()
    local classCommand = ns.ClassCommands and ns.ClassCommands[mode]
    if classCommand then
        classCommand()
        return
    end
    if mode == "weapons" then
        if ns.PrintWeaponTargets then ns.PrintWeaponTargets(true) end
        return
    end
    if (mode == "" or mode == "show") and ns.ToggleBarPanel then
        ns.ToggleBarPanel()
        return
    end
    if mode == "binds" then
        if ns.ApplyGameBinds then ns.ApplyGameBinds() end
        return
    end
    if mode ~= "apply" and mode ~= "undo" and mode ~= "utility" and mode ~= "unutility" then
        local extra = ""
        for name in pairs(ns.ClassCommands or {}) do extra = extra .. name .. ", " end
        Report(ns.ClassTitle .. " bars: use /classbars apply, undo, utility, unutility, " .. extra .. "binds, or weapons.")
        return
    end
    local active = ns.ActiveTree()
    local utility = mode == "utility" or mode == "unutility"
    if mode == "apply" and selectedPreset and active and selectedPreset ~= active then
        Report("Switch to " .. selectedPreset .. " to apply that preset.")
        return
    end
    local spec = active or selectedPreset or (mode == "undo" and lastPreset)
    if not utility and not plans[spec] then
        Report("Open /classbars and select the " .. table.concat(ns.Specs, " or ") .. " preset.")
        return
    end
    local page = C_ActionBar and C_ActionBar.GetActionBarPage or GetActionBarPage
    if InCombatLockdown() or GetCursorInfo() or not page or page() ~= 1 then
        Report(ns.ClassTitle .. " bars: leave combat, empty your cursor and select action page 1.")
        return
    end

    if utility then
        ApplyUtilities(spec or "Unassigned", mode == "unutility")
        return true
    end

    if mode == "undo" then
        local undo = undoPreset[spec]
        if not undo then
            Report("No preset application to undo this session.")
            return
        end
        local restored, message = undo()
        if restored then undoPreset[spec] = nil end
        Report(message)
        return restored
    end
    local saved = ns.GetSavedBarPreset(spec)
    local applied, message, undo
    if saved then
        applied, message, undo = ns.ApplyCapturedBarLayout(saved, spec, true)
        if undo then undoPreset[spec], lastPreset = undo, spec end
        Report(message)
    else
        applied = ApplyPreset(spec)
    end
    if ns.AfterApply then ns.AfterApply(spec) end -- e.g. the Shaman's totem sets
    return applied
end

SlashCmdList.EUICLASSBARS = function(msg) return ns.RunBarCommand(msg) end
