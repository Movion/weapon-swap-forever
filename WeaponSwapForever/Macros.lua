local _, addon = ...
local L = addon.VALUES

local Macros = {}
addon.Macros = Macros

local MAX_LENGTH = 255
local QUESTION_MARK_ICON = 134400 -- with #showtooltip the bar shows the ability icon

local function equip(slot, itemID)
    return ("/equipslot %d item:%d"):format(slot, itemID)
end

local function joinList(items)
    if #items <= 1 then
        return items[1] or ""
    end
    return L.LIST_AND:format(table.concat(items, ", ", 1, #items - 1), items[#items])
end

function Macros.displayName(spec)
    return (spec.spell and C_Spell.GetSpellName(spec.spell)) or spec.label or spec.name
end

function Macros.freeSlots()
    local _, count = GetNumMacros()
    local max = Constants.MacroConsts.MAX_CHARACTER_MACROS
    return max - count, count, max
end

-- The weapon a rogue ability switches back to after it is cast, if any.
function Macros.returnWeapon(spec, weapons)
    local returnRole = addon.profile.returnRole
    if not returnRole or spec.fixed then
        return nil
    end
    local role = addon.roleOf(spec)
    if role == returnRole then
        return nil
    end
    local back = weapons[returnRole]
    if back and back ~= weapons[role] then
        return back
    end
end

function Macros.usesRole(spec, roleKey)
    local role = addon.roleOf(spec)
    if role == roleKey or spec.off == roleKey then
        return true
    end
    local returnRole = addon.profile.returnRole
    return returnRole == roleKey and not spec.fixed and role ~= returnRole
end

function Macros.specsUsing(roleKey)
    local list = {}
    for _, spec in ipairs(addon.specs()) do
        if Macros.usesRole(spec, roleKey) then
            list[#list + 1] = spec
        end
    end
    return list
end

-- Returns the macro body, or nil plus "setup" (with the missing role key)
-- or "blocked" (with a message).
function Macros.build(spec, weapons)
    local role = addon.roleOf(spec)
    local weapon = weapons[role]
    if not weapon then
        return nil, "setup", role
    end
    if spec.off and not weapons[spec.off] then
        return nil, "setup", spec.off
    end
    local spell = spec.spell and C_Spell.GetSpellName(spec.spell)
    if spec.spell and not spell then
        return nil, "blocked", L.STATUS_SPELL_MISSING
    end
    local before = spec.before and C_Spell.GetSpellName(spec.before)

    local lines = { "#showtooltip " .. (spell or ("item:%d"):format(weapon)), addon.MARKER }
    if spec.stance then
        lines[#lines + 1] = "/cast " .. spell
    end
    lines[#lines + 1] = equip(addon.MAIN_HAND, weapon)
    if spec.off then
        lines[#lines + 1] = equip(addon.OFF_HAND, weapons[spec.off])
    end
    if before then
        lines[#lines + 1] = "/cast " .. before
    end
    if spell and not spec.stance then
        lines[#lines + 1] = "/cast " .. spell
    end
    local back = Macros.returnWeapon(spec, weapons)
    if back then
        lines[#lines + 1] = equip(addon.MAIN_HAND, back)
    end
    return table.concat(lines, "\n")
end

local function findCharacterMacro(name)
    local _, count = GetNumMacros()
    local base = Constants.MacroConsts.MAX_ACCOUNT_MACROS
    local found, body
    for index = base + 1, base + count do
        local currentName, _, currentBody = GetMacroInfo(index)
        if currentName and currentName:lower() == name:lower() then
            if found or currentName ~= name or not currentBody
                or not currentBody:find("\n" .. addon.MARKER .. "\n", 1, true) then
                return nil, nil, true
            end
            found, body = index, currentBody
        end
    end
    return found, body
end

-- Returns index, body, conflict, legacy.
function Macros.find(spec)
    local index, body, conflict = findCharacterMacro(spec.name)
    if not index and not conflict and spec.legacyName then
        local legacyIndex, legacyBody = findCharacterMacro(spec.legacyName)
        return legacyIndex, legacyBody, false, legacyIndex ~= nil
    end
    return index, body, conflict, false
end

function Macros.state(spec, weapons)
    local db = addon.db
    local body, kind, detail = Macros.build(spec, weapons or db.weapons)
    if not body then
        if kind == "setup" then
            local role = addon.findRole(detail)
            return { state = "setup", text = L.STATUS_SAVE_ROLE:format(role and role.label or detail), role = detail }
        end
        return { state = "blocked", text = detail }
    end
    local index, current, conflict, legacy = Macros.find(spec)
    if conflict then
        return { state = "blocked", text = L.STATUS_NAME_CONFLICT, body = body }
    end
    if #body > MAX_LENGTH then
        return { state = "blocked", text = L.STATUS_TOO_LONG, body = body }
    end
    if not index then
        local free, count, max = Macros.freeSlots()
        if free <= 0 then
            return { state = "blocked", text = L.STATUS_FULL:format(count, max), body = body }
        end
        return { state = "missing", text = L.STATUS_MISSING, body = body }
    end
    if not legacy and current == body then
        return { state = "ready", text = L.STATUS_READY, body = body, index = index }
    end
    local written = db.written[spec.name]
    if not legacy and written and current ~= written then
        return { state = "edited", text = L.STATUS_EDITED, body = body, index = index }
    end
    return { state = "outdated", text = L.STATUS_OUTDATED, body = body, index = index }
end

-- Writes one macro. Returns true on success, or false plus a message.
function Macros.write(spec, body)
    local name = spec.name
    local index, _, conflict, legacy = Macros.find(spec)
    if conflict then
        return false, L.STATUS_NAME_CONFLICT
    end
    if #body > MAX_LENGTH then
        return false, L.STATUS_TOO_LONG
    end
    local ok
    if index then
        ok = pcall(EditMacro, index, legacy and name or nil, nil, body)
    else
        local free, count, max = Macros.freeSlots()
        if free <= 0 then
            return false, L.STATUS_FULL:format(count, max)
        end
        ok = pcall(CreateMacro, name, QUESTION_MARK_ICON, body, true)
    end
    if ok then
        local _, actual = findCharacterMacro(name)
        if actual == body then
            addon.db.written[name] = body
            return true
        end
    end
    return false, L.STATUS_SAVE_FAILED
end

-- Writes the given macros and reports one summary line.
-- headline: why this happens ("New dagger saved"); nil for a manual request.
-- onlyOutdated: repair mode; touches only existing macros the addon wrote.
function Macros.apply(specs, headline, onlyOutdated)
    if InCombatLockdown() then
        addon.say(L.COMBAT_SAVE)
        return
    end
    local db = addon.db
    local changed, failed, waiting = {}, {}, {}
    addon.syncing = true
    for _, spec in ipairs(specs) do
        local status = Macros.state(spec)
        local name = Macros.displayName(spec)
        local wanted
        if onlyOutdated then
            wanted = status.state == "outdated"
        else
            wanted = status.state == "outdated" or status.state == "edited" or status.state == "missing"
        end
        if wanted then
            local ok, message = Macros.write(spec, status.body)
            if ok then
                changed[#changed + 1] = name
                db.changes[spec.name] = { time = time(), text = headline or L.REASON_MANUAL }
            else
                failed[#failed + 1] = L.MACRO_FAILED:format(name, message)
            end
        elseif status.state == "blocked" and not onlyOutdated then
            failed[#failed + 1] = L.MACRO_FAILED:format(name, status.text)
        elseif status.state == "setup" and not onlyOutdated then
            waiting[#waiting + 1] = name
        end
    end
    addon.syncing = false

    if onlyOutdated and #changed == 0 and #failed == 0 then
        if addon.refreshMenu then
            addon.refreshMenu()
        end
        return
    end
    local parts = {}
    if #changed > 0 then
        parts[#parts + 1] = L.MACROS_UPDATED:format(joinList(changed))
    elseif #failed == 0 and #waiting == 0 then
        parts[#parts + 1] = #specs > 0 and L.MACROS_CURRENT or L.NO_MACROS_USE
    end
    if #waiting > 0 then
        parts[#parts + 1] = L.MACROS_WAITING:format(joinList(waiting))
    end
    for _, message in ipairs(failed) do
        parts[#parts + 1] = message
    end
    local summary = table.concat(parts, " ")
    addon.say(headline and (headline .. ": " .. summary) or summary)
end

function Macros.repair()
    Macros.apply(addon.specs(), L.REASON_REPAIRED:format(addon.VERSION), true)
end

Macros.INDICATORS = {
    good = "Interface\\COMMON\\Indicator-Green",
    warn = "Interface\\COMMON\\Indicator-Yellow",
    bad = "Interface\\COMMON\\Indicator-Red",
    idle = "Interface\\COMMON\\Indicator-Gray",
}

function Macros.indicator(tone)
    return "|T" .. Macros.INDICATORS[tone] .. ":12:12|t"
end

-- What saving itemID (plus shieldID) for roleKey would do to each macro.
-- Returns colored lines and the display names of unaffected macros.
function Macros.preview(roleKey, itemID, shieldID)
    local db = addon.db
    local weapons = setmetatable({ [roleKey] = itemID }, { __index = db.weapons })
    if shieldID then
        weapons.shield = shieldID
    end
    local lines, unchanged = {}, {}
    local free = Macros.freeSlots()
    for _, spec in ipairs(addon.specs()) do
        local name = Macros.displayName(spec)
        if Macros.usesRole(spec, roleKey) or (shieldID and spec.off == "shield") then
            local after = Macros.state(spec, weapons)
            local tone, text
            if after.state == "ready" then
                tone, text = "idle", L.PREVIEW_SAME
            elseif after.state == "outdated" then
                tone, text = "good", L.PREVIEW_UPDATE
            elseif after.state == "edited" then
                tone, text = "warn", L.PREVIEW_OVERWRITE
            elseif after.state == "missing" then
                if free > 0 then
                    tone, text = "good", L.PREVIEW_CREATE
                    free = free - 1
                else
                    local _, count, max = Macros.freeSlots()
                    tone, text = "bad", L.STATUS_FULL:format(count, max)
                end
            elseif after.state == "setup" then
                tone, text = "idle", after.text
            else
                tone, text = "bad", after.text
            end
            lines[#lines + 1] = ("%s %s: %s"):format(Macros.indicator(tone), name, text)
        else
            unchanged[#unchanged + 1] = name
        end
    end
    return lines, unchanged
end

function Macros.previewText(roleKey, itemID, shieldID)
    local lines, unchanged = Macros.preview(roleKey, itemID, shieldID)
    local text = #lines > 0 and (L.PREVIEW_HEADING .. "\n" .. table.concat(lines, "\n")) or L.NO_MACROS_USE
    if #unchanged > 0 then
        text = text .. "\n|cffa0a0a0" .. L.PREVIEW_UNCHANGED:format(joinList(unchanged)) .. "|r"
    end
    return text
end

local function weaponName(roleKey)
    local info = addon.savedItem(roleKey)
    if info then
        return addon.coloredName(info)
    end
    local role = addon.findRole(roleKey)
    return L.ROLE_NOT_SAVED:format(role and role.label or roleKey)
end

-- Plain-language description of what pressing the macro does.
function Macros.describe(spec)
    local weapons = addon.db.weapons
    local role = addon.roleOf(spec)
    local spell = spec.spell and C_Spell.GetSpellName(spec.spell)
    local parts = {}
    if spec.stance then
        parts[#parts + 1] = L.DESC_STANCE:format(spell or "?", weaponName(role))
        if spec.off then
            parts[#parts + 1] = L.DESC_ALSO_EQUIP:format(weaponName(spec.off))
        end
        return table.concat(parts, " ")
    end
    parts[#parts + 1] = L.DESC_EQUIP:format(weaponName(role))
    local before = spec.before and C_Spell.GetSpellName(spec.before)
    if before and spell then
        parts[#parts + 1] = L.DESC_CAST_EITHER:format(before, spell)
    elseif spell then
        parts[#parts + 1] = L.DESC_CAST:format(spell)
    end
    if Macros.returnWeapon(spec, weapons) then
        parts[#parts + 1] = L.DESC_RETURN:format(weaponName(addon.profile.returnRole))
    elseif addon.profile.returnRole and not spec.fixed and role ~= addon.profile.returnRole
        and not weapons[addon.profile.returnRole] then
        parts[#parts + 1] = L.DESC_RETURN_LATER
    end
    return table.concat(parts, " ")
end

-- Icons for the row: what happens, left to right.
-- Each entry is { kind = "item", role = key } or { kind = "spell", spell = id }.
function Macros.chain(spec)
    local role = addon.roleOf(spec)
    local chain = {}
    if spec.stance then
        chain[#chain + 1] = { kind = "spell", spell = spec.spell }
        chain[#chain + 1] = { kind = "item", role = role, switch = true }
        if spec.off then
            chain[#chain + 1] = { kind = "item", role = spec.off }
        end
        return chain
    end
    chain[#chain + 1] = { kind = "item", role = role, switch = true }
    if spec.spell then
        chain[#chain + 1] = { kind = "spell", spell = spec.spell }
    end
    if Macros.returnWeapon(spec, addon.db.weapons) then
        chain[#chain + 1] = { kind = "item", role = addon.profile.returnRole }
    end
    return chain
end

-- Switches a macro to the next weapon role and rewrites it.
function Macros.switchRole(spec)
    if InCombatLockdown() then
        addon.say(L.COMBAT_SAVE)
        return
    end
    local roles = addon.profile.switchRoles
    local current = addon.roleOf(spec)
    local nextRole = roles[1]
    for index, key in ipairs(roles) do
        if key == current then
            nextRole = roles[index % #roles + 1]
        end
    end
    addon.db.roles[spec.name] = nextRole
    local role = addon.findRole(nextRole)
    Macros.apply({ spec }, L.REASON_ROLE:format(Macros.displayName(spec), role.label))
end

function Macros.addAbility(identifier)
    if InCombatLockdown() then
        addon.say(L.COMBAT_SAVE)
        return false
    end
    identifier = (identifier or ""):match("^%s*(.-)%s*$")
    local spell = identifier ~= "" and C_Spell.GetSpellInfo(tonumber(identifier) or identifier)
    if not spell or C_Spell.IsSpellPassive(spell.spellID)
        or not C_SpellBook.FindSpellBookSlotForSpell(spell.spellID) then
        addon.say(L.SPELL_NOT_LEARNED)
        return false
    end
    for _, spec in ipairs(addon.specs()) do
        if spec.spell and C_Spell.GetSpellName(spec.spell) == spell.name then
            addon.say(L.ALREADY_IN_MENU:format(spell.name))
            return false
        end
    end
    local db = addon.db
    local spec = { name = "WSF " .. spell.spellID, spell = spell.spellID }
    db.custom[#db.custom + 1] = spec
    db.roles[spec.name] = addon.profile.defaultRole
    Macros.apply({ spec }, L.REASON_ADDED:format(spell.name))
    return true
end

function Macros.removeCustom(spec)
    if InCombatLockdown() then
        addon.say(L.COMBAT_SAVE)
        return
    end
    local db = addon.db
    local index, _, conflict = Macros.find(spec)
    if index and not conflict then
        DeleteMacro(index)
    end
    for i = #db.custom, 1, -1 do
        if db.custom[i].name == spec.name then
            table.remove(db.custom, i)
        end
    end
    db.roles[spec.name], db.changes[spec.name], db.written[spec.name] = nil, nil, nil
    addon.say(L.ABILITY_REMOVED:format(Macros.displayName(spec)))
end
