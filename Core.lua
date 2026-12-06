local _, ns = ...

-- One addon for every class with a plan: Classes/<Class>.lua fill in the class data and ns.ActiveTree,
-- the shared engine (Bars, Transfer, Items, Picker, Keyboard, Weapons) runs only when they did.
-- Saved variables keep the old per-class keys (_shamanSavedBarPresets, _hunterSavedBarPresets, ...).
local token = select(2, UnitClass("player"))
ns.ClassToken = token
ns.ClassTitle = token:sub(1, 1) .. token:sub(2):lower()
function ns.Key(name) return "_" .. token:lower() .. name end
