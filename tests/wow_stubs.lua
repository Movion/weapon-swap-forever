-- Minimal stand-ins for the WoW API, enough to run the addon's logic offline.
local stubs = {}

local SPELLS = {
    [53] = "Backstab",
    [71] = "Defensive Stance",
    [1752] = "Sinister Strike",
    [2457] = "Battle Stance",
    [8676] = "Ambush",
    [14251] = "Riposte",
    [1776] = "Gouge",
}

-- itemID -> equip location, class, subclass
stubs.ITEMS = {
    [100] = { "INVTYPE_WEAPON", 2, 7 },      -- sword
    [101] = { "INVTYPE_WEAPON", 2, 7 },      -- second sword
    [200] = { "INVTYPE_WEAPON", 2, 15 },     -- dagger
    [201] = { "INVTYPE_WEAPON", 2, 15 },     -- second dagger
    [300] = { "INVTYPE_SHIELD", 4, 6 },      -- shield
    [400] = { "INVTYPE_2HWEAPON", 2, 8 },    -- two-hander
}

function stubs.install(class)
    stubs.macros = {}
    stubs.messages = {}
    stubs.combat = false
    stubs.equipped = {}

    _G.Enum = { ItemClass = { Weapon = 2 }, ItemWeaponSubclass = { Dagger = 15, Fishingpole = 20 } }
    _G.Constants = { MacroConsts = { MAX_ACCOUNT_MACROS = 120, MAX_CHARACTER_MACROS = 18 } }
    _G.C_Spell = {
        GetSpellName = function(id) return SPELLS[id] end,
        GetSpellTexture = function() return 1 end,
        GetSpellInfo = function(id)
            for spellID, name in pairs(SPELLS) do
                if spellID == id or name == id then
                    return { spellID = spellID, name = name }
                end
            end
        end,
        IsSpellPassive = function() return false end,
    }
    _G.C_SpellBook = { FindSpellBookSlotForSpell = function() return 1 end }
    _G.C_Item = {
        GetItemInfoInstant = function(id)
            local item = stubs.ITEMS[id]
            if item then
                return id, nil, nil, item[1], 1, item[2], item[3]
            end
        end,
        GetItemNameByID = function(id) return "Item" .. id end,
    }
    _G.GetNumMacros = function() return 0, #stubs.macros end
    _G.GetMacroInfo = function(index)
        local macro = stubs.macros[index - 120]
        if macro then
            return macro.name, 1, macro.body
        end
    end
    _G.CreateMacro = function(name, _, body)
        stubs.macros[#stubs.macros + 1] = { name = name, body = body }
        return #stubs.macros + 120
    end
    _G.EditMacro = function(index, name, _, body)
        local macro = stubs.macros[index - 120]
        if name then
            macro.name = name
        end
        macro.body = body
    end
    _G.DeleteMacro = function(index) table.remove(stubs.macros, index - 120) end
    _G.GetInventoryItemID = function(_, slot) return stubs.equipped[slot] end
    _G.GetInventoryItemLink = function() return nil end
    _G.InCombatLockdown = function() return stubs.combat end
    _G.GetLocale = function() return "enUS" end
    _G.UnitClass = function() return class, class end
    _G.time = os.time
    _G.date = os.date
    _G.print = function(message) stubs.messages[#stubs.messages + 1] = message end
    _G.SlashCmdList = {}
    _G.StaticPopupDialogs = {}
    _G.UISpecialFrames = {}
    _G.C_Timer = { After = function() end }
    local frame = setmetatable({}, { __index = function() return function() end end })
    _G.CreateFrame = function() return frame end
end

function stubs.lastMessage()
    return stubs.messages[#stubs.messages] or ""
end

function stubs.macro(name)
    for _, macro in ipairs(stubs.macros) do
        if macro.name == name then
            return macro
        end
    end
end

return stubs
