local _, ns = ...
if ns.ClassToken ~= "ROGUE" then return end
-- Same structure as the Shaman / Hunter layouts. Fields: spell id (any rank: resolved by name), name,
-- user mouseover macro wanted, addon macro label (see addonMacros / accountMacros). Unlearned spells stay
-- empty and are placed when trained (FillNewSpells in RogueTransfer.lua).
-- Keys: Q-G rotation · C Kick (interrupt spot) · Z/G columns crowd control · V stun · Shift+Q/E/R offensive
-- cooldowns · 1-5 stealth, poisons, racial · Shift+1-5 defensives · Ctrl+C Sprint (travel spot).
-- Stealth: EllesmereUI pages bar 1 to slots 73-84 while stealthed, so the same keys hold the openers.
-- Leveling build: Mobalytics (Djexde) Combat 16/35/0 - Riposte 22, Blade Flurry 32, Adrenaline Rush 42,
-- Cold Blood 59; Shank (24) is a Forever baseline ability.
local shared = {
    [1] = { 1752, "Sinister Strike", false, "EUI Strike" }, -- Q: Riposte first when it's up
    [2] = { 2098, "Eviscerate" },                   -- E
    [3] = { 5171, "Slice and Dice" },               -- R
    [4] = { 1329283, "Shank" },                     -- T: on cooldown below 60 energy
    [5] = { 8647, "Expose Armor" },                 -- F: high-health mobs
    [6] = { 1776, "Gouge" },                        -- G
    [7] = { 2094, "Blind" },                        -- Z
    [8] = { 1966, "Feint" },                        -- X
    [9] = { 1766, "Kick" },                         -- C: interrupt spot
    [10] = { 408, "Kidney Shot" },                  -- V
    [11] = { 1943, "Rupture" },                     -- Mouse 5
    [12] = { 2764, "Throw" },                       -- Mouse 4: pull
    -- stealthed (bar 1 page 7): openers on the rotation keys, the rest mirrors the base keys
    [73] = { 1752, "Sinister Strike", false, "EUI Opener" }, -- Q: Cheap Shot once learned (26)
    [74] = { 703, "Garrote" },                      -- E
    [75] = { 8676, "Ambush" },                      -- R: needs a dagger
    [76] = { 6770, "Sap" },                         -- T
    [77] = { 921, "Pick Pocket" },                  -- F
    [78] = { 1725, "Distract", false, "EUI Distract" }, -- G: at the cursor
    [79] = { 2094, "Blind" },                       -- Z
    [80] = { 1966, "Feint" },                       -- X
    [81] = { 1766, "Kick" },                        -- C
    [82] = { 408, "Kidney Shot" },                  -- V
    [83] = { 1943, "Rupture" },                     -- Mouse 5
    [84] = { 2764, "Throw" },                       -- Mouse 4
    [61] = { 0, "Burst", false, "EUI Burst" },      -- Shift+Q: trinket + damage racial + Adrenaline Rush
    [65] = { 53, "Backstab" },                      -- Shift+T: dagger option
    [51] = { 1804, "Pick Lock" },                   -- Ctrl+E
    [52] = { 1842, "Disarm Trap" },                 -- Ctrl+R
    [57] = { 2983, "Sprint" },                      -- Ctrl+C: travel spot
    [60] = { 0, "Mount", false, "EUI Mount" },      -- Ctrl+Mouse 4 and Shift+Space
    -- keys 1-5
    [37] = { 1784, "Stealth", false, "EUI Stealth" },        -- 1: never breaks stealth
    [38] = { 0, "Main-hand poison", false, "EUI MH Poison" }, -- 2
    [39] = { 0, "Off-hand poison", false, "EUI OH Poison" },  -- 3
    [40] = { 20577, "Cannibalize" },                         -- 4: Undead racial
    -- defensives (Shift+1-5)
    [42] = { 5277, "Evasion" },                              -- Shift+1
    [43] = { 1856, "Vanish" },                               -- Shift+2
    [44] = { 0, "Healing Potion", false, "EUI Best Heal" },  -- Shift+3
    [45] = { 0, "Bandage", false, "EUI Best Bandage" },      -- Shift+4
    [46] = { 7744, "Will of the Forsaken" },                 -- Shift+5: Undead racial
    -- Bar 6: low frequency, click
    [145] = { 2842, "Poisons" },
    [146] = { 2836, "Detect Traps" },
}
local plans = {
    -- Mobalytics' leveling build: its active talents (Adrenaline Rush rides in EUI Burst)
    ["Combat"] = {
        [62] = { 13877, "Blade Flurry" },           -- Shift+E: 2+ mobs, with Evasion if they hit hard
        [63] = { 14177, "Cold Blood" },             -- Shift+R: before Eviscerate
        [64] = { 14251, "Riposte" },                -- Shift+F: also first in EUI Strike
    },
}
local layoutClear = { ["Combat"] = {} }
ns.BarShared, ns.LayoutClear = shared, layoutClear
ns.BarPlans = plans

-- Character macros created on apply; %s is the client's spell name.
local addonMacros = {
    -- Mobalytics: Riposte is skipped while it isn't usable, so this is Sinister Strike otherwise
    ["EUI Strike"] = "#showtooltip %s\n/startattack\n/cast Riposte\n/cast %s",
    -- stealth opener: Cheap Shot once learned, Sinister Strike before that
    ["EUI Opener"] = "#showtooltip\n/startattack\n/cast Cheap Shot\n/cast %s",
    ["EUI Stealth"] = "#showtooltip %s\n/cast !%s",
    ["EUI Distract"] = "#showtooltip %s\n/cast [@cursor] %s",
    ["EUI Burst"] = true, -- body built in EnsureAddonMacro
    -- random favorite mount (all mounts if none is a favorite); dismounts when mounted
    ["EUI Mount"] = C_MountJournal and C_MountJournal.SummonByID
        and "#showtooltip\n/run if IsMounted() then Dismount() else C_MountJournal.SummonByID(0) end"
        or "#showtooltip\n/dismount [mounted]",
}
local accountMacros = {}
-- trinket, a damage racial (none for Undead), then Adrenaline Rush once learned (EUI Burst)
local burstSpells = { 20572, 33697, 33702, 20554, 26296, 26297, 13750 }
local fixedIcons = { ["EUI Mount"] = 64657 }

-- No own EllesmereUI profile: the rogue uses the active one (the Shaman DPS profile already has the
-- same action bar layout and DPS-sized party frames).
-- shortcut: one plan (Combat, the Mobalytics leveling build); add talent-group detection like
-- ShamanProfiles.ActiveTree when Assassination / Subtlety plans exist.
ns.ActiveTree = function() return "Combat" end

ns.Specs = { "Combat" }
ns.AddonMacros, ns.AccountMacros = addonMacros, accountMacros
ns.BurstSpells, ns.FixedIcons = burstSpells, fixedIcons
ns.ItemOptions = { "EUI Best Heal", "EUI MH Poison", "EUI OH Poison", "EUI Best Bandage", "EUI Trinket 1", "EUI Trinket 2" }
-- 73-84: bar 1 while stealthed (EllesmereUI form paging), saved and applied like the regular keys
ns.ExtraSlots = {}
for slot = 73, 84 do ns.ExtraSlots[slot] = true end
ns.Zones = {
    { "Rotation", { 0.50, 0.42, 0.74 }, { 1, 2, 3, 4, 5, 11, 12, 64, 65 } },
    { "Control", { 0.30, 0.62, 0.50 }, { 6, 7, 8, 9, 10 } },
    { "Stealth", { 0.74, 0.40, 0.54 }, { 37, 73, 74, 75, 76, 77, 78, 79, 80, 81, 82, 83, 84 } },
    { "Cooldowns", { 0.82, 0.48, 0.30 }, { 61, 62, 63, 42, 43, 44, 45, 46 } },
    { "Utility", { 0.58, 0.55, 0.50 }, { 38, 39, 40, 51, 52, 57, 60 } },
}

-- Weapon targets per two-level bracket, Horde Undead Rogue, from classicwowforever.com (weapons/rogue,
-- "Swords, maces, axes" track for Combat, daggers before level 11; updated 22 Nov 2026, Forever build
-- 1.60.1). { bracket start level, item id, name, source }. Slow main hand, fast off hand; Dual Wield at 10.
-- shortcut: static list for one race and track; refresh it from the site when it changes.
ns.WeaponLanes = {
    { "Main hand", 16, {
        { 1, 3268, "Forsaken Dagger", "quest The Scarlet Crusade, Tirisfal Glades (4)" },
        { 3, 2494, "Stiletto", "weapon vendor" },
        { 5, 7166, "Copper Dagger", "Blacksmithing 25 (BoE)" },
        { 11, 3489, "Thick War Axe", "Blacksmithing 45 (BoE)" },
        { 13, 15445, "Hammer of Orgrimmar", "quest Hidden Enemies, Orgrimmar (Ragefire Chasm)" },
        { 17, 271218, "Vileblood Scimitar", "Viktor the Vile, Ruins of Lordaeron" },
        { 19, 1292, "Butcher's Cleaver", "Razorclaw the Butcher, Shadowfang Keep" },
        { 27, 16886, "Outlaw Sabre", "quest Baron Aquanis, Ashenvale (30)" },
        { 29, 6692, "Pronged Reaver", "Charlga Razorflank, Razorfen Kraul" },
        { 37, 279887, "I'lalai Flayer", "quest A Tale Spun Around the Fire, Stranglethorn Vale (40)" },
        { 39, 10823, "Vanquisher's Sword", "quest Bring the End, Razorfen Downs (42)" },
        { 45, 9478, "Ripsaw", "Chief Ukorz Sandscalp, Zul'Farrak" },
        { 49, 11702, "Grizzle's Skinner", "Grizzle, Blackrock Depths" },
        { 55, 22404, "Willey's Back Scratcher", "Cannon Master Willey, Stratholme" },
        { 57, 12940, "Dal'Rend's Sacred Charge", "Warchief Rend Blackhand, Blackrock Spire" },
    } },
    { "Off hand", 17, {
        { 9, 7166, "Copper Dagger", "Blacksmithing 25 (BoE)" },
        { 11, 7298, "Blade of Cunning", "rogue quest The Deathstalkers, Undercity (13)" },
        { 13, 14151, "Chanting Blade", "Jergosh the Invoker, Ragefire Chasm" },
        { 15, 6448, "Tail Spike", "Skum, Wailing Caverns" },
        { 23, 6220, "Meteor Shard", "Archmage Arugal, Shadowfang Keep" },
        { 27, 6681, "Thornspike", "Aggem Thorncurse, Razorfen Kraul" },
        { 29, 7683, "Bloody Brass Knuckles", "Interrogator Vishas, Scarlet Monastery" },
        { 37, 10761, "Coldrage Dagger", "Amnennar the Coldbringer, Razorfen Downs" },
        { 39, 6802, "Sword of Omen", "quest Into The Scarlet Monastery (42)" },
        { 45, 17752, "Satyr's Lash", "Lord Vyletongue, Maraudon" },
        { 49, 12774, "Dawn's Edge", "Blacksmithing 250 (BoE)" },
        { 55, 22317, "Lefty's Brass Knuckle", "Arena Spoils, Blackrock Depths" },
    } },
    { "Ranged", 18, {
        { 1, 2947, "Small Throwing Knife", "weapon vendor" },
        { 3, 2946, "Balanced Throwing Dagger", "weapon vendor" },
        { 11, 287063, "Serrated Knife", "weapon vendor" },
        { 13, 272999, "Barbaric Crossbow", "Oggleflint, Ragefire Chasm" },
        { 19, 6469, "Venomstrike", "Lord Serpentis, Wailing Caverns" },
        { 21, 3463, "Silver Star", "quest Scramble, Stonetalon Mountains (24)" },
        { 31, 274160, "Quilrager Throwing Axe", "Agathelos the Raging, Razorfen Kraul" },
        { 41, 274646, "Arch of the Covenant", "Sergeant Bly, Zul'Farrak" },
        { 47, 17717, "Megashot Rifle", "Tinkerer Gizlock, Maraudon" },
        { 53, 12653, "Riphook", "Shadow Hunter Vosh'gajin, Blackrock Spire" },
        { 55, 13173, "Flightblade Throwing Axe", "War Master Voone, Blackrock Spire" },
    } },
}
