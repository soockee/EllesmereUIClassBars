local _, ns = ...
if ns.ClassToken ~= "HUNTER" then return end
-- Same structure as the Shaman layout. Fields: spell id (any rank: resolved by name), name, user
-- mouseover macro wanted, addon macro label (see addonMacros / accountMacros). Unlearned spells stay
-- empty and are placed when trained (FillNewSpells in HunterTransfer.lua).
-- Keys: Q-G rotation · C peel (interrupt spot) · X Tranquilizing Shot (purge spot) · Shift+Q/E/R offensive
-- cooldowns · 1-5 pet (healing-area spot) · Shift+1-5 defensives · Z/G columns traps · V column counters
-- · Ctrl Z/X/C/G aspects · Shift+Mouse 4 Aspect of the Hawk (shield spot) · Bar 6/7 low frequency.
local shared = {
    [1] = { 3044, "Arcane Shot", false, "EUI Hawk" }, -- Q: Summon Hawk once talented (25), else Arcane Shot
    [2] = { 1978, "Serpent Sting" },                -- E
    [3] = { 1130, "Hunter's Mark", false, "EUI Mark" }, -- R: mouseover, else target
    [4] = { 2643, "Multi-Shot" },                   -- T
    [5] = { 2973, "Raptor Strike", false, "EUI Melee" }, -- F: melee (+ Mongoose Bite)
    [6] = { 2974, "Wing Clip" },                    -- G
    [7] = { 1499, "Freezing Trap", false, "EUI Freeze Trap" }, -- Z: stops you and the pet breaking it
    [8] = { 19801, "Tranquilizing Shot" },          -- X: purge spot
    [9] = { 5116, "Concussive Shot" },              -- C: peel / slow (interrupt spot)
    [10] = { 1513, "Scare Beast" },                 -- V
    [11] = { 20736, "Distracting Shot" },           -- Mouse 5
    [12] = { 1543, "Flare", false, "EUI Flare" },   -- Mouse 4: at the cursor
    [49] = { 75, "Auto Shot", false, "EUI Auto Shot" }, -- Ctrl+Q: never toggles off
    [50] = { 3044, "Arcane Shot" },                 -- Ctrl+W: high-armor mobs (shares Summon Hawk's cooldown)
    [52] = { 19506, "Trueshot Aura" },              -- Ctrl+R: Mobalytics build, level 56
    [61] = { 0, "Burst", false, "EUI Burst" },      -- Shift+Q: trinket + damage racial + Bestial Wrath
    [62] = { 3045, "Rapid Fire" },                  -- Shift+E
    [64] = { 1495, "Mongoose Bite" },               -- Shift+F
    [65] = { 1510, "Volley", false, "EUI Volley" }, -- Shift+T: AoE at the cursor
    [69] = { 19434, "Aimed Shot" },                 -- Shift+C: opener (baseline in Forever)
    [66] = { 13809, "Frost Trap" },                 -- Shift+G
    [67] = { 13795, "Immolation Trap" },            -- Shift+Z
    [68] = { 13813, "Explosive Trap" },             -- Shift+X
    [70] = { 3034, "Viper Sting" },                 -- Shift+V
    [71] = { 3043, "Scorpid Sting" },               -- Shift+Mouse 5
    [72] = { 13165, "Aspect of the Hawk" },         -- Shift+Mouse 4
    [51] = { 6197, "Eagle Eye" },                   -- Ctrl+E
    [54] = { 20043, "Aspect of the Wild" },         -- Ctrl+G
    [55] = { 13163, "Aspect of the Monkey" },       -- Ctrl+Z
    [56] = { 13159, "Aspect of the Pack" },         -- Ctrl+X
    [57] = { 5118, "Aspect of the Cheetah" },       -- Ctrl+C: travel (Ghost Wolf spot)
    [60] = { 0, "Mount", false, "EUI Mount" },      -- Ctrl+Mouse 4 and Shift+Space
    -- pet area (keys 1-5)
    [37] = { 0, "Pet Attack", false, "EUI Pet Attack" },     -- 1
    [38] = { 136, "Mend Pet" },                              -- 2
    [39] = { 6991, "Feed Pet" },                             -- 3
    [40] = { 883, "Call Pet", false, "EUI Pet Up" },         -- 4: call, else revive
    [41] = { 0, "Pet Follow", false, "EUI Pet Follow" },     -- 5
    -- defensives (Shift+1-5)
    [42] = { 5384, "Feign Death", false, "EUI Feign" },      -- Shift+1: stops a cast first
    [43] = { 781, "Disengage" },                             -- Shift+2
    [44] = { 0, "Healing Potion", false, "EUI Best Heal" },  -- Shift+3
    [45] = { 0, "Bandage", false, "EUI Best Bandage" },      -- Shift+4
    [46] = { 0, "Drink", false, "EUI Best Drink" },          -- Shift+5
    -- Bar 6 / 7: low frequency, click
    [145] = { 1515, "Tame Beast" },
    [146] = { 1462, "Beast Lore" },
    [147] = { 982, "Revive Pet" },
    [148] = { 2641, "Dismiss Pet" },
    [149] = { 1002, "Eyes of the Beast" },
    [150] = { 13161, "Aspect of the Beast" },
    [151] = { 1494, "Track Beasts" },
    [152] = { 19883, "Track Humanoids" },
    [153] = { 19884, "Track Undead" },
    [154] = { 19885, "Track Hidden" },
    [155] = { 19880, "Track Elementals" },
    [156] = { 19878, "Track Demons" },
    [157] = { 19882, "Track Giants" },
    [158] = { 19879, "Track Dragonkin" },
    -- Skyborne racials
    [159] = { 1259686, "Skysight" },
    [160] = { 1259416, "Walk on Air" },
}
local plans = {
    -- Polestar's leveling build (31/20/0): its two active talents
    ["Beast Mastery"] = {
        [63] = { 19577, "Intimidation" },           -- Shift+R
    },
}
local layoutClear = { ["Beast Mastery"] = {} }
ns.BarShared, ns.LayoutClear = shared, layoutClear
ns.BarPlans = plans

-- Character macros created on apply; %s is the client's spell name.
local addonMacros = {
    -- Mobalytics (Feor): Summon Hawk replaces Arcane Shot; an unlearned first line is skipped
    ["EUI Hawk"] = "#showtooltip\n/cast Summon Hawk\n/cast %s",
    ["EUI Mark"] = "#showtooltip %s\n/cast [@mouseover,harm,nodead][] %s",
    -- from the Forever hunter wiki (github.com/classic-hunter/forever-hunter/wiki/Hunter-Macros)
    ["EUI Auto Shot"] = "#showtooltip\n/targetenemy [noexists][dead][help]\n/cast !%s",
    ["EUI Melee"] = "#showtooltip %s\n/stopcasting\n/cast %s\n/startattack\n/cast Mongoose Bite",
    ["EUI Feign"] = "#showtooltip %s\n/stopcasting\n/cast %s",
    -- traps can't be placed in combat: the first press feigns, the next one traps
    ["EUI Freeze Trap"] = "#showtooltip %s\n/stopattack\n/cast %s\n/cast [combat] Feign Death\n/petstay [@pettarget,harm]\n/petpassive [@pettarget,harm]",
    ["EUI Flare"] = "#showtooltip %s\n/cast [@cursor] %s",
    ["EUI Volley"] = "#showtooltip %s\n/cast [@cursor] %s",
    -- call the pet; dead (or dead and gone) revives it. The second line only fires when Call Pet can't.
    ["EUI Pet Up"] = "#showtooltip %s\n/cast [@pet,dead] Revive Pet; [nopet] %s\n/cast [nopet] Revive Pet",
    ["EUI Burst"] = true, -- body built in EnsureAddonMacro
    -- no spell: plan entries with spell id 0 use it as is
    -- wiki version with defensive instead of passive: while leveling the pet still picks up adds on you
    ["EUI Pet Attack"] = "#showtooltip\n/targetenemy [noexists][dead][help]\n/petdefensive\n/petattack\n/cast Charge\n/cast Dash\n/cast Dive",
    ["EUI Pet Follow"] = "#showtooltip\n/petfollow",
    -- random favorite mount (all mounts if none is a favorite); dismounts when mounted
    ["EUI Mount"] = C_MountJournal and C_MountJournal.SummonByID
        and "#showtooltip\n/run if IsMounted() then Dismount() else C_MountJournal.SummonByID(0) end"
        or "#showtooltip\n/dismount [mounted]",
}
local accountMacros = {}
-- trinket, a damage racial (none for Skyborne), then Bestial Wrath once learned (EUI Burst)
local burstSpells = { 20572, 33697, 33702, 20554, 26296, 26297, 19574 }
local fixedIcons = { ["EUI Mount"] = 64657, ["EUI Pet Attack"] = 1515, ["EUI Pet Follow"] = 883 }

-- No own EllesmereUI profile: the hunter uses the active one (the Shaman DPS profile already has the
-- same action bar layout and DPS-sized party frames).
-- shortcut: one plan (Beast Mastery, the Polestar leveling build); add talent-group detection like
-- ShamanProfiles.ActiveTree when Marksmanship / Survival plans exist.
ns.ActiveTree = function() return "Beast Mastery" end

ns.Specs = { "Beast Mastery" }
ns.AddonMacros, ns.AccountMacros = addonMacros, accountMacros
ns.BurstSpells, ns.FixedIcons = burstSpells, fixedIcons
ns.ItemOptions = { "EUI Best Heal", "EUI Best Mana", "EUI Best Drink", "EUI Best Bandage", "EUI Trinket 1", "EUI Trinket 2" }
ns.Zones = {
    { "Shots", { 0.50, 0.42, 0.74 }, { 1, 2, 3, 4, 9, 11, 8, 49, 50, 65, 69, 52 } },
    { "Melee & traps", { 0.30, 0.62, 0.50 }, { 5, 6, 64, 7, 66, 67, 68 } },
    { "Pet", { 0.74, 0.40, 0.54 }, { 37, 38, 39, 40, 41 } },
    { "Cooldowns", { 0.82, 0.48, 0.30 }, { 61, 62, 63, 42, 43, 44, 45, 46 } },
    { "Aspects & utility", { 0.58, 0.55, 0.50 }, { 72, 55, 56, 57, 54, 51, 10, 70, 71, 12, 60 } },
}

-- Weapon targets per two-level bracket, Horde Windshaper Skyborne Hunter, from classicwowforever.com
-- (weapons/hunter, updated 22 Nov 2026, Forever build 1.60.1). { bracket start level, item id, name, source }.
-- Ranged is the main lane; for Beast Mastery the two-hander is a stat stick.
-- shortcut: static list for one race; refresh it from the site when it changes or for another race.
-- Polestar's gear advice still judges the items you actually loot.
ns.WeaponLanes = {
    { "Ranged", 18, {
        { 1, 2505, "Polished Shortbow", "weapon vendor" },
        { 3, 2506, "Hornwood Recurve Bow", "weapon vendor" },
        { 5, 273877, "Windswept Shortbow", "quest Among the Faithful, Zephras Isle (8)" },
        { 9, 277110, "Zephrali Bow", "vendor Falfaan Halfwind, Zephras Isle" },
        { 11, 11303, "Fine Shortbow", "weapon vendor" },
        { 13, 272999, "Barbaric Crossbow", "Oggleflint, Ragefire Chasm" },
        { 19, 6469, "Venomstrike", "Lord Serpentis, Wailing Caverns" },
        { 21, 3078, "Naga Heartpiercer", "Lady Sarevess, Blackfathom Deeps" },
        { 23, 273843, "Fallenroot Longbow", "Lorgus Jett, Blackfathom Deeps" },
        { 25, 273033, "Gravespike Repeater", "Atrexis the Grave Knight, City of Dalaran" },
        { 27, 273029, "Golemsight Long Gun", "Relic Guardian, Excavation Site: Wetlands" },
        { 31, 274084, "Quilboar Blaster", "quest A Vengeful Fate, Razorfen Kraul" },
        { 33, 274293, "Spellsever Crossbow", "Arcanist Doan, Scarlet Monastery" },
        { 39, 9400, "Baelog's Shortbow", "Baelog, Uldaman" },
        { 41, 274646, "Arch of the Covenant", "Sergeant Bly, Zul'Farrak" },
        { 47, 17717, "Megashot Rifle", "Tinkerer Gizlock, Maraudon" },
        { 53, 12651, "Blackcrow", "Shadow Hunter Vosh'gajin, Blackrock Spire" },
    } },
    { "Two-hand", 16, {
        { 1, 2489, "Two-handed Sword", "weapon vendor" },
        { 5, 7955, "Copper Claymore", "Blacksmithing 25" },
        { 9, 263407, "Empyrean Greatsword", "quest Confront Lorthuna, Zephras Isle (12)" },
        { 13, 15424, "Axe of Orgrimmar", "quest Hidden Enemies, Orgrimmar (Ragefire Chasm)" },
        { 15, 271203, "Segmented Spider Leg", "Witherfang, Ruins of Lordaeron" },
        { 21, 6905, "Reef Axe", "Gelihast, Blackfathom Deeps" },
        { 25, 6909, "Strike of the Hydra", "Aku'mai, Blackfathom Deeps" },
        { 27, 273046, "Guardian's Dualblade", "Unstable Sentinel, City of Dalaran" },
        { 29, 273037, "Felbough Arm", "Fel Ancient, City of Dalaran" },
        { 37, 10758, "X'caliboar", "Ragglesnout, Razorfen Downs" },
        { 39, 275001, "Bloodied Gutslicer", "War Handler Ashka, Krol'dok Stronghold" },
        { 41, 9416, "Grimlok's Charge", "Grimlok, Uldaman" },
        { 53, 11931, "Dreadforge Retaliator", "Emperor Dagran Thaurissan, Blackrock Depths" },
        { 57, 18520, "Barbarous Blade", "King Gordok, Dire Maul" },
    } },
}
