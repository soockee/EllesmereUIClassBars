local _, ns = ...
if ns.ClassToken ~= "HUNTER" then return end

-- Two-hawk timer for Summon Hawk (BM talent). One icon per hawk with its time left; a dim slot
-- means that hawk is gone and it is time to recast. Timed from each successful cast.
-- shortcut: a hawk that dies early still shows until its 18 s end; the combat log is protected in
-- this client, so there is no despawn event to listen to.
-- Drag it while /classbars is open. Shown in combat or while a hawk is out, once the talent is learned.
local HAWK = 1293241
local DURATION = 18 -- tooltip: "continuing its assault for 18 sec"
local MAX_HAWKS = 2 -- tooltip: "Only 2 hawks can be active at once"
local SIZE = 36

local hawks = {} -- { expires = GetTime() }, oldest first
local frame = CreateFrame("Frame", "EUIHunterHawks", UIParent)
frame:SetSize(SIZE * MAX_HAWKS + 4 * (MAX_HAWKS - 1), SIZE)
frame:SetMovable(true)
frame:SetClampedToScreen(true)
frame:EnableMouse(false) -- only grabbable while the /classbars panel is open (ns.SetTrackersMovable)
frame:RegisterForDrag("LeftButton")
frame:SetScript("OnDragStart", frame.StartMoving)
frame:SetScript("OnDragStop", function(self)
    self:StopMovingOrSizing()
    local point, _, relPoint, x, y = self:GetPoint()
    EllesmereUIDB._hunterHawkPos = { point, relPoint, x, y }
end)
frame:Hide()

-- outline + label shown while movable, so it reads as draggable
local outline = CreateFrame("Frame", nil, frame, "BackdropTemplate")
outline:SetPoint("TOPLEFT", -6, 20)
outline:SetPoint("BOTTOMRIGHT", 6, -6)
outline:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8X8", edgeFile = "Interface\\Buttons\\WHITE8X8", edgeSize = 1 })
outline:SetBackdropColor(1, 0.82, 0, 0.12)
outline:SetBackdropBorderColor(1, 0.82, 0, 0.9)
outline:SetFrameLevel(frame:GetFrameLevel())
local label = outline:CreateFontString(nil, "OVERLAY", "GameFontNormalSmall")
label:SetPoint("TOP", 0, -4)
label:SetText("Hawk timer - drag to move")
outline:Hide()
local movable = false

local slots = {}
for i = 1, MAX_HAWKS do
    local slot = CreateFrame("Frame", nil, frame)
    slot:SetSize(SIZE, SIZE)
    slot:SetPoint("LEFT", frame, "LEFT", (i - 1) * (SIZE + 4), 0)
    slot.icon = slot:CreateTexture(nil, "ARTWORK")
    slot.icon:SetAllPoints()
    slot.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    slot.cd = CreateFrame("Cooldown", nil, slot, "CooldownFrameTemplate")
    slot.cd:SetAllPoints()
    slot.cd:SetReverse(true) -- drains like a buff
    slot.cd:SetHideCountdownNumbers(false)
    slots[i] = slot
end

local function Known() return IsPlayerSpell(HAWK) end

local function Update()
    local now = GetTime()
    for i = #hawks, 1, -1 do
        if hawks[i].expires <= now then table.remove(hawks, i) end
    end
    local texture = C_Spell.GetSpellTexture(HAWK)
    for i, slot in ipairs(slots) do
        local hawk = hawks[i]
        slot.icon:SetTexture(texture)
        slot.icon:SetDesaturated(not hawk and not movable)
        slot:SetAlpha((hawk or movable) and 1 or 0.35)
        if hawk then slot.cd:SetCooldown(hawk.expires - DURATION, DURATION) else slot.cd:Clear() end
    end
    frame:SetShown(movable or (Known() and (UnitAffectingCombat("player") or #hawks > 0)))
end

-- called by the /classbars panel on show / hide; above the panel so it can be grabbed
function ns.SetTrackersMovable(on)
    movable = on
    frame:EnableMouse(on)
    frame:SetFrameStrata(on and "FULLSCREEN" or "MEDIUM")
    outline:SetShown(on)
    Update()
end

local function Add()
    -- a third hawk: assume the oldest one leaves (the cap is 2)
    if #hawks >= MAX_HAWKS then table.remove(hawks, 1) end
    hawks[#hawks + 1] = { expires = GetTime() + DURATION }
    C_Timer.After(DURATION + 0.05, Update)
    Update()
end

frame:RegisterEvent("PLAYER_ENTERING_WORLD")
frame:RegisterEvent("SPELLS_CHANGED")
frame:RegisterEvent("PLAYER_REGEN_DISABLED")
frame:RegisterEvent("PLAYER_REGEN_ENABLED")
frame:RegisterUnitEvent("UNIT_SPELLCAST_SUCCEEDED", "player")
frame:SetScript("OnEvent", function(_, event, ...)
    if event == "UNIT_SPELLCAST_SUCCEEDED" then
        local _, _, spellID = ...
        if C_Spell.GetSpellName(spellID) == C_Spell.GetSpellName(HAWK) then Add() end
    else
        if event == "PLAYER_ENTERING_WORLD" then
            local pos = EllesmereUIDB._hunterHawkPos
            frame:ClearAllPoints()
            if pos then
                frame:SetPoint(pos[1], UIParent, pos[2], pos[3], pos[4])
            else
                frame:SetPoint("CENTER", UIParent, "CENTER", 0, -180)
            end
        end
        Update()
    end
end)
