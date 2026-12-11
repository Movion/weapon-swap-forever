local _, addon = ...
local L = addon.VALUES

addon.VERSION = "2.0.0"
addon.MAIN_HAND = 16
addon.OFF_HAND = 17
addon.MARKER = "# WeaponSwapForever"
addon.EMPTY_ICON = "Interface\\Icons\\INV_Misc_QuestionMark"

local MAIN_HAND, OFF_HAND = addon.MAIN_HAND, addon.OFF_HAND

-- Each ability references a weapon role. Saving a new weapon for a role
-- updates every macro that uses that role.
addon.profiles = {
    ROGUE = {
        defaultRole = "main",
        returnRole = "main",
        switchRoles = { "main", "dagger" },
        roles = {
            { key = "main", label = L.ROLE_MAIN, slot = MAIN_HAND, saved = L.SAVED_MAIN, choice = L.CHOICE_MAIN },
            { key = "dagger", label = L.ROLE_DAGGER, slot = MAIN_HAND, dagger = true,
                saved = L.SAVED_DAGGER, choice = L.CHOICE_DAGGER },
        },
        macros = {
            { name = "WSF Sinister", legacyName = "WSF Finster", spell = 1752, before = 14251, role = "main" },
            { name = "WSF Ambush", legacyName = "WSF Hinterhalt", spell = 8676, role = "dagger" },
            { name = "WSF Backstab", legacyName = "WSF Meucheln", spell = 53, role = "dagger" },
            { name = "WSF Main Hand", legacyName = "WSF Hauptwaffe", label = L.MAIN_HAND_MACRO, role = "main", fixed = true },
        },
    },
    WARRIOR = {
        defaultRole = "offense",
        switchRoles = { "offense", "defense" },
        roles = {
            { key = "offense", label = L.ROLE_OFFENSE, slot = MAIN_HAND, saved = L.SAVED_OFFENSE, choice = L.CHOICE_OFFENSE },
            { key = "defense", label = L.ROLE_DEFENSE, slot = MAIN_HAND, withShield = true,
                saved = L.SAVED_DEFENSE, choice = L.CHOICE_DEFENSE, saveLabel = L.SAVE_WITH_SHIELD },
            { key = "shield", label = L.ROLE_SHIELD, slot = OFF_HAND, shield = true,
                saved = L.SAVED_SHIELD, choice = L.CHOICE_SHIELD },
        },
        macros = {
            { name = "WSF Offense", spell = 2457, role = "offense", stance = true, fixed = true },
            { name = "WSF Defense", spell = 71, role = "defense", off = "shield", stance = true, fixed = true },
        },
    },
}

function addon.say(message)
    print("|cffffd100" .. L.ADDON_NAME .. "|r " .. message)
    addon.lastMessage = message
    if addon.refreshMenu then
        addon.refreshMenu()
    end
end

function addon.findRole(key)
    for _, role in ipairs(addon.profile.roles) do
        if role.key == key then
            return role
        end
    end
end

function addon.roleOf(spec)
    if spec.fixed then
        return spec.role
    end
    return addon.db.roles[spec.name] or spec.role or addon.profile.defaultRole
end

function addon.specs()
    local list = {}
    for _, spec in ipairs(addon.profile.macros) do
        list[#list + 1] = spec
    end
    for _, spec in ipairs(addon.db.custom) do
        list[#list + 1] = spec
    end
    return list
end

function addon.isSwitchable(spec)
    return not spec.fixed and addon.profile.switchRoles ~= nil
end

function addon.equipmentType(itemID)
    local _, _, _, location, icon, class, subclass = C_Item.GetItemInfoInstant(itemID)
    return location, class, subclass, icon
end

local function isDagger(itemID)
    local _, class, subclass = addon.equipmentType(itemID)
    return class == Enum.ItemClass.Weapon and subclass == Enum.ItemWeaponSubclass.Dagger
end

-- Picks the role an old fixed-item assignment becomes.
function addon.roleForItem(profile, db, itemID, spec)
    for _, key in ipairs(profile.switchRoles or {}) do
        if db.weapons[key] == itemID then
            return key
        end
    end
    if profile.returnRole and isDagger(itemID) then
        return "dagger"
    end
    return (spec and spec.role) or profile.defaultRole
end

local function findSpec(profile, db, name)
    for _, spec in ipairs(profile.macros) do
        if spec.name == name then
            return spec
        end
    end
    for _, spec in ipairs(db.custom) do
        if spec.name == name then
            return spec
        end
    end
end

function addon.migrate(db, profile)
    db.weapons = db.weapons or {}
    db.links = db.links or {}
    db.custom = db.custom or {}
    db.roles = db.roles or {}
    db.changes = db.changes or {}
    db.written = db.written or {}
    local assigned = db.assigned
    if not assigned then
        return db
    end
    for _, spec in ipairs(addon.profiles.ROGUE.macros) do
        local legacy = assigned[spec.legacyName]
        if legacy then
            assigned[spec.name] = assigned[spec.name] or legacy
            assigned[spec.legacyName] = nil
        end
    end
    for name, item in pairs(assigned) do
        local spec = findSpec(profile, db, name)
        if spec and not spec.fixed and type(item) == "table" and item.id and not db.roles[name] then
            db.roles[name] = addon.roleForItem(profile, db, item.id, spec)
        end
    end
    db.assigned = nil
    return db
end

function addon.itemInfo(itemID, link)
    if not itemID then
        return nil
    end
    local location, class, subclass, icon = addon.equipmentType(itemID)
    local name = link and link:match("%[(.-)%]")
    if not name and C_Item.GetItemNameByID then
        name = C_Item.GetItemNameByID(itemID)
    end
    return {
        id = itemID,
        link = link,
        icon = icon,
        name = name or L.ITEM_NUMBER:format(itemID),
        color = link and link:match("|c(%x%x%x%x%x%x%x%x)"),
        location = location,
        class = class,
        subclass = subclass,
    }
end

function addon.savedItem(roleKey)
    local db = addon.db
    return addon.itemInfo(db.weapons[roleKey], db.links[roleKey])
end

function addon.equippedItem(slot)
    return addon.itemInfo(GetInventoryItemID("player", slot), GetInventoryItemLink("player", slot))
end

function addon.coloredName(info)
    if not info then
        return nil
    end
    return info.color and ("|c" .. info.color .. info.name .. "|r") or info.name
end

function addon.readEquipped(role, sourceSlot)
    local slot = sourceSlot or role.slot
    local itemID = GetInventoryItemID("player", slot)
    if not itemID then
        return nil, role.shield and L.EQUIP_SHIELD or L.EQUIP_WEAPON_FIRST:format(role.label)
    end
    local location, class, subclass = addon.equipmentType(itemID)
    if role.shield then
        if location ~= "INVTYPE_SHIELD" then
            return nil, L.EQUIP_SHIELD
        end
    elseif class ~= Enum.ItemClass.Weapon then
        return nil, L.EQUIP_WEAPON_FIRST:format(role.label)
    elseif role.dagger and subclass ~= Enum.ItemWeaponSubclass.Dagger then
        return nil, L.EQUIP_DAGGER
    elseif role.dagger and location == "INVTYPE_WEAPONOFFHAND" then
        return nil, L.OFF_HAND_ONLY_DAGGER
    elseif role.withShield and location == "INVTYPE_2HWEAPON" then
        return nil, L.EQUIP_ONE_HAND
    end
    return { id = itemID, link = GetInventoryItemLink("player", slot) }
end

-- Saves the equipped item(s) for a role and rewrites every macro that uses it.
function addon.saveEquipped(roleKey, sourceSlot)
    if InCombatLockdown() then
        addon.say(L.COMBAT_SAVE)
        return false
    end
    local target = addon.findRole(roleKey)
    if not target then
        return false
    end
    local selection = {}
    for _, role in ipairs(addon.profile.roles) do
        if role.key == roleKey or (role.shield and target.withShield) then
            local item, message = addon.readEquipped(role, role.key == roleKey and sourceSlot or nil)
            if not item then
                addon.say(message)
                return false
            end
            selection[role.key] = item
        end
    end
    local db = addon.db
    for key, item in pairs(selection) do
        db.weapons[key], db.links[key] = item.id, item.link
    end
    if addon.Prompt then
        addon.Prompt.close()
    end
    addon.Macros.apply(addon.Macros.specsUsing(roleKey), target.saved)
    return true
end

-- Shared widgets ------------------------------------------------------------

function addon.createButton(parent, label, width, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(width, 22)
    button:SetText(label)
    button:SetScript("OnClick", onClick)
    return button
end

function addon.createIcon(parent, size)
    local button = CreateFrame("Button", nil, parent)
    button:SetSize(size, size)
    button.border = button:CreateTexture(nil, "BACKGROUND")
    button.border:SetAllPoints()
    button.icon = button:CreateTexture(nil, "ARTWORK")
    button.icon:SetPoint("TOPLEFT", 2, -2)
    button.icon:SetPoint("BOTTOMRIGHT", -2, 2)
    button.icon:SetTexCoord(0.07, 0.93, 0.07, 0.93)
    button:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square", "ADD")
    addon.setIcon(button, nil)
    return button
end

-- color: "ffRRGGBB" hex, "spell" for an ability, or nil for empty.
function addon.setIcon(button, texture, color)
    button.icon:SetTexture(texture or addon.EMPTY_ICON)
    button.icon:SetDesaturated(not texture)
    button.icon:SetAlpha(texture and 1 or 0.5)
    local r, g, b = 0.3, 0.3, 0.3
    if color == "spell" then
        r, g, b = 0.6, 0.5, 0.25
    elseif color then
        r = tonumber(color:sub(3, 4), 16) / 255
        g = tonumber(color:sub(5, 6), 16) / 255
        b = tonumber(color:sub(7, 8), 16) / 255
    end
    button.border:SetColorTexture(r, g, b)
end

function addon.showItemTooltip(owner, info, extra)
    GameTooltip:SetOwner(owner, "ANCHOR_RIGHT")
    if info and info.link then
        GameTooltip:SetHyperlink(info.link)
    elseif info then
        GameTooltip:SetItemByID(info.id)
    end
    if extra then
        GameTooltip:AddLine(extra, 0.5, 0.8, 1, true)
    end
    GameTooltip:Show()
end

-- Events --------------------------------------------------------------------

local function repairStamp()
    return addon.VERSION .. ":" .. GetLocale()
end

local function runRepairIfDue()
    if not addon.repairDue or InCombatLockdown() then
        return
    end
    addon.repairDue = false
    addon.Macros.repair()
    addon.db.repairStamp = repairStamp()
end

local watcher = CreateFrame("Frame")
watcher:RegisterEvent("PLAYER_LOGIN")
watcher:SetScript("OnEvent", function(self)
    self:UnregisterEvent("PLAYER_LOGIN")
    local _, class = UnitClass("player")
    local profile = addon.profiles[class]
    if not profile then
        return
    end
    addon.profile = profile
    WeaponSwapForeverDB = WeaponSwapForeverDB or {}
    addon.db = addon.migrate(WeaponSwapForeverDB, profile)
    addon.repairDue = addon.db.repairStamp ~= repairStamp()
    C_Timer.After(2, runRepairIfDue)

    local previousMain = GetInventoryItemID("player", MAIN_HAND)
    local previousOff = GetInventoryItemID("player", OFF_HAND)
    local scheduled, pending

    local function checkEquipment()
        scheduled = false
        if InCombatLockdown() then
            pending = true
            return
        end
        pending = false
        local main = GetInventoryItemID("player", MAIN_HAND)
        local off = GetInventoryItemID("player", OFF_HAND)
        local mainChanged, offChanged = main ~= previousMain, off ~= previousOff
        previousMain, previousOff = main, off
        if mainChanged or offChanged then
            local active = addon.Prompt.active
            if active then
                local sameItem = (active.slot == MAIN_HAND and main == active.id)
                    or (active.slot == OFF_HAND and off == active.id)
                if not sameItem then
                    addon.Prompt.close()
                elseif active.shield and off ~= active.shield then
                    addon.Prompt.close()
                    mainChanged = true
                end
            end
            addon.Prompt.check(main, off, mainChanged, offChanged)
            if addon.refreshMenu then
                addon.refreshMenu()
            end
        end
    end

    self:RegisterEvent("PLAYER_EQUIPMENT_CHANGED")
    self:RegisterUnitEvent("UNIT_INVENTORY_CHANGED", "player")
    self:RegisterEvent("PLAYER_REGEN_ENABLED")
    self:RegisterEvent("PLAYER_REGEN_DISABLED")
    self:RegisterEvent("UPDATE_MACROS")
    self:SetScript("OnEvent", function(_, event, slot)
        if event == "PLAYER_REGEN_ENABLED" then
            runRepairIfDue()
        end
        if addon.refreshMenu and not addon.syncing
            and (event == "UPDATE_MACROS" or event == "PLAYER_REGEN_ENABLED" or event == "PLAYER_REGEN_DISABLED") then
            addon.refreshMenu()
        end
        local equipmentChanged = event == "UNIT_INVENTORY_CHANGED"
            or (event == "PLAYER_EQUIPMENT_CHANGED" and (slot == MAIN_HAND or slot == OFF_HAND))
        if not scheduled and (equipmentChanged or (event == "PLAYER_REGEN_ENABLED" and pending)) then
            scheduled = true
            C_Timer.After(0.1, checkEquipment)
        end
    end)
end)

-- Slash command -------------------------------------------------------------

SLASH_WEAPONSWAPFOREVER1 = "/wsf"
SlashCmdList.WEAPONSWAPFOREVER = function(input)
    if not addon.profile then
        addon.say(L.CLASS_SUPPORT)
        return
    end
    local command = (input or ""):match("^%s*(.-)%s*$"):lower()

    if command == "" or command == "menu" then
        addon.Prompt.close()
        addon.openMenu()
        return
    end

    if command == "status" then
        for _, role in ipairs(addon.profile.roles) do
            local info = addon.savedItem(role.key)
            addon.say(role.label .. ": " .. (info and (info.link or info.name) or L.NOT_SAVED))
        end
        return
    end

    if command == "sync" then
        if InCombatLockdown() then
            addon.say(L.COMBAT_SAVE)
            return
        end
        addon.Prompt.close()
        addon.Macros.apply(addon.specs(), nil)
        return
    end

    for _, role in ipairs(addon.profile.roles) do
        if command == role.key then
            addon.saveEquipped(role.key)
            return
        end
    end

    addon.say(addon.profile.returnRole and L.HELP_ROGUE or L.HELP_WARRIOR)
    addon.say(L.HELP_COMMON)
end

function WeaponSwapForever_OnCompartmentClick()
    SlashCmdList.WEAPONSWAPFOREVER("menu")
end
