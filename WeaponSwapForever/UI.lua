local _, addon = ...
local L = addon.VALUES
local Macros = addon.Macros

local WIDTH = 580
local CARD_HEIGHT = 60
local ROW_HEIGHT = 36
local VISIBLE_ROWS = 6
local CHAIN_X = 160
local PLUS_ICON = "Interface\\Buttons\\UI-PlusButton-Up"

local STATE_TONE = {
    ready = "good",
    outdated = "warn",
    edited = "warn",
    blocked = "bad",
    setup = "idle",
    missing = "idle",
}

local TONE_COLOR = {
    good = { 0.4, 0.9, 0.5 },
    warn = { 1, 0.82, 0 },
    bad = { 1, 0.42, 0.36 },
    idle = { 0.7, 0.7, 0.7 },
}

local menu, content, footer, addRow, macrosHeading
local cards, rows = {}, {}

StaticPopupDialogs.WEAPON_SWAP_FOREVER_REMOVE = {
    text = L.REMOVE_CONFIRM,
    button1 = L.REMOVE,
    button2 = L.CANCEL,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    OnAccept = function(_, spec)
        Macros.removeCustom(spec)
    end,
}

local function formatTime(timestamp)
    if date("%Y%m%d", timestamp) == date("%Y%m%d") then
        return date("%H:%M", timestamp)
    end
    return date("%Y-%m-%d", timestamp)
end

local function isCustom(spec)
    return spec.role == nil
end

local function nextRoleLabel(spec)
    local roles = addon.profile.switchRoles
    local current = addon.roleOf(spec)
    for index, key in ipairs(roles) do
        if key == current then
            return addon.findRole(roles[index % #roles + 1]).label
        end
    end
    return addon.findRole(roles[1]).label
end

local function macroIcon(spec)
    if spec.spell then
        return C_Spell.GetSpellTexture(spec.spell), "spell"
    end
    local info = addon.savedItem(addon.roleOf(spec))
    return info and info.icon, info and info.color
end

-- Weapon cards --------------------------------------------------------------

local function showSaveTooltip(button, role)
    GameTooltip:SetOwner(button, "ANCHOR_RIGHT")
    GameTooltip:AddLine(role.saveLabel or L.SAVE_EQUIPPED, 1, 0.82, 0)
    local item, message = addon.readEquipped(role)
    local shield
    if item and role.withShield then
        shield, message = addon.readEquipped(addon.findRole("shield"))
        item = shield and item
    end
    if not item then
        GameTooltip:AddLine(message, 1, 0.42, 0.36, true)
    else
        local info = addon.itemInfo(item.id, item.link)
        GameTooltip:AddLine(L.SAVE_TOOLTIP:format(addon.coloredName(info), role.label), 1, 1, 1, true)
        GameTooltip:AddLine(" ")
        GameTooltip:AddLine(Macros.previewText(role.key, item.id, shield and shield.id), 1, 1, 1, true)
    end
    GameTooltip:Show()
end

local function createCard(index, role, top)
    local card = CreateFrame("Frame", nil, menu)
    card:SetSize(WIDTH - 36, CARD_HEIGHT - 6)
    card:SetPoint("TOPLEFT", 18, top - (index - 1) * CARD_HEIGHT)
    local background = card:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(0, 0, 0, 0.3)

    card.icon = addon.createIcon(card, 44)
    card.icon:SetPoint("LEFT", 6, 0)
    card.icon:SetScript("OnEnter", function(self)
        local info = addon.savedItem(role.key)
        if info then
            addon.showItemTooltip(self, info)
        else
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(role.label, 1, 0.82, 0)
            GameTooltip:AddLine(L.NOT_SAVED_HINT, 1, 1, 1, true)
            GameTooltip:Show()
        end
    end)
    card.icon:SetScript("OnLeave", GameTooltip_Hide)

    local roleText = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    roleText:SetPoint("TOPLEFT", card.icon, "TOPRIGHT", 10, 1)
    roleText:SetText(role.label:upper())

    card.name = card:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    card.name:SetPoint("TOPLEFT", roleText, "BOTTOMLEFT", 0, -2)
    card.name:SetWidth(WIDTH - 290)
    card.name:SetJustifyH("LEFT")
    card.name:SetWordWrap(false)

    card.usedLabel = card:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    card.usedLabel:SetPoint("TOPLEFT", card.name, "BOTTOMLEFT", 0, -4)
    card.usedLabel:SetText(L.USED_BY)
    card.usedIcons = {}
    card.usedCount = card:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")

    card.save = addon.createButton(card, role.saveLabel or L.SAVE_EQUIPPED, 180, function()
        addon.saveEquipped(role.key)
    end)
    card.save:SetPoint("RIGHT", -8, 0)
    card.save:SetScript("OnEnter", function(self) showSaveTooltip(self, role) end)
    card.save:SetScript("OnLeave", GameTooltip_Hide)
    card.save:SetMotionScriptsWhileDisabled(true)
    card.role = role
    return card
end

local function refreshCard(card, combat)
    local info = addon.savedItem(card.role.key)
    addon.setIcon(card.icon, info and info.icon, info and info.color)
    card.name:SetText(info and addon.coloredName(info) or ("|cff808080" .. L.NOT_SAVED .. "|r"))

    local users = Macros.specsUsing(card.role.key)
    local previous = card.usedLabel
    for index, spec in ipairs(users) do
        local icon = card.usedIcons[index]
        if not icon then
            icon = addon.createIcon(card, 18)
            icon:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(Macros.displayName(self.spec), 1, 0.82, 0)
                GameTooltip:AddLine(Macros.describe(self.spec), 1, 1, 1, true)
                GameTooltip:Show()
            end)
            icon:SetScript("OnLeave", GameTooltip_Hide)
            card.usedIcons[index] = icon
        end
        icon.spec = spec
        icon:ClearAllPoints()
        icon:SetPoint("LEFT", previous, "RIGHT", 4, 0)
        addon.setIcon(icon, macroIcon(spec))
        icon:Show()
        previous = icon
    end
    for index = #users + 1, #card.usedIcons do
        card.usedIcons[index]:Hide()
    end
    card.usedCount:ClearAllPoints()
    card.usedCount:SetPoint("LEFT", previous, "RIGHT", 6, 0)
    local count = L.USED_BY_NONE
    if #users == 1 then
        count = L.MACRO_COUNT_ONE
    elseif #users > 1 then
        count = L.MACRO_COUNT:format(#users)
    end
    card.usedCount:SetText(count)
    card.save:SetEnabled(not combat)
end

-- Macro rows ----------------------------------------------------------------

local function showRowTooltip(row)
    local spec, status = row.spec, row.status
    local tone = STATE_TONE[status.state]
    GameTooltip:SetOwner(row, "ANCHOR_RIGHT")
    GameTooltip:AddLine(Macros.displayName(spec), 1, 0.82, 0)
    GameTooltip:AddLine(L.TOOLTIP_MACRO_NAME:format(spec.name), 0.6, 0.6, 0.6)
    GameTooltip:AddLine(Macros.describe(spec), 1, 1, 1, true)
    local color = TONE_COLOR[tone]
    GameTooltip:AddLine(Macros.indicator(tone) .. " " .. status.text, color[1], color[2], color[3], true)
    if status.state == "edited" then
        GameTooltip:AddLine(L.TOOLTIP_EDITED, 0.7, 0.7, 0.7, true)
    end
    local change = addon.db.changes[spec.name]
    if change then
        GameTooltip:AddLine(L.LAST_CHANGE:format(formatTime(change.time), change.text), 0.7, 0.7, 0.7, true)
    end
    if addon.isSwitchable(spec) then
        GameTooltip:AddLine(L.HINT_CLICK_WEAPON:format(nextRoleLabel(spec)), 0.5, 0.8, 1, true)
    end
    GameTooltip:Show()
end

local function onChainEnter(icon)
    local entry, spec = icon.entry, icon:GetParent().spec
    if entry.kind == "spell" then
        GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
        GameTooltip:SetSpellByID(entry.spell)
        GameTooltip:Show()
        return
    end
    local hint = entry.switch and addon.isSwitchable(spec) and L.HINT_CLICK_WEAPON:format(nextRoleLabel(spec)) or nil
    local info = addon.savedItem(entry.role)
    if info then
        addon.showItemTooltip(icon, info, hint)
    else
        GameTooltip:SetOwner(icon, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.ROLE_NOT_SAVED:format(addon.findRole(entry.role).label), 1, 1, 1, true)
        if hint then
            GameTooltip:AddLine(hint, 0.5, 0.8, 1, true)
        end
        GameTooltip:Show()
    end
end

local function onChainClick(icon)
    local spec = icon:GetParent().spec
    if icon.entry.kind == "item" and icon.entry.switch and addon.isSwitchable(spec) then
        GameTooltip:Hide()
        Macros.switchRole(spec)
    end
end

local function onAction(button)
    local row = button:GetParent()
    local spec, status = row.spec, row.status
    if InCombatLockdown() then
        addon.say(L.COMBAT_SAVE)
        return
    end
    if status.state == "ready" then
        PickupMacro(status.index)
        addon.say(L.PLACE_MACRO_HINT:format(Macros.displayName(spec)))
    else
        Macros.apply({ spec }, nil)
    end
end

local function createRow(index, width)
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(width, ROW_HEIGHT)
    row:SetPoint("TOPLEFT", 0, -(index - 1) * ROW_HEIGHT)
    row:EnableMouse(true)
    local background = row:CreateTexture(nil, "BACKGROUND")
    background:SetAllPoints()
    background:SetColorTexture(1, 0.82, 0, 0.06)
    background:Hide()
    row:SetScript("OnEnter", function(self)
        background:Show()
        showRowTooltip(self)
    end)
    row:SetScript("OnLeave", function()
        background:Hide()
        GameTooltip:Hide()
    end)

    row.name = row:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    row.name:SetPoint("LEFT", 6, 0)
    row.name:SetWidth(CHAIN_X - 12)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)

    row.chain, row.arrows = {}, {}
    for position = 1, 3 do
        local icon = addon.createIcon(row, 26)
        icon:SetPoint("LEFT", CHAIN_X + (position - 1) * 42, 0)
        icon:SetScript("OnEnter", onChainEnter)
        icon:SetScript("OnLeave", GameTooltip_Hide)
        icon:SetScript("OnClick", onChainClick)
        row.chain[position] = icon
        if position > 1 then
            local arrow = row:CreateFontString(nil, "OVERLAY", "GameFontDisable")
            arrow:SetPoint("RIGHT", icon, "LEFT", -3, 0)
            arrow:SetText(">")
            row.arrows[position] = arrow
        end
    end

    row.indicator = row:CreateTexture(nil, "ARTWORK")
    row.indicator:SetSize(14, 14)
    row.indicator:SetPoint("LEFT", CHAIN_X + 3 * 42 + 8, 0)

    row.remove = CreateFrame("Button", nil, row, "UIPanelCloseButton")
    row.remove:SetSize(24, 24)
    row.remove:SetPoint("RIGHT", -2, 0)
    row.remove:SetScript("OnClick", function(self)
        local spec = self:GetParent().spec
        StaticPopup_Show("WEAPON_SWAP_FOREVER_REMOVE", Macros.displayName(spec), nil, spec)
    end)
    row.remove:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.REMOVE_TOOLTIP, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    row.remove:SetScript("OnLeave", GameTooltip_Hide)

    row.action = addon.createButton(row, "", 120, onAction)
    row.action:SetPoint("RIGHT", -30, 0)
    return row
end

local ACTION_LABELS = {
    ready = L.PLACE_ON_BAR,
    missing = L.CREATE,
    outdated = L.UPDATE,
    edited = L.UPDATE,
    setup = L.PLACE_ON_BAR,
    blocked = L.PLACE_ON_BAR,
}

local function refreshRow(row, spec, combat)
    row.spec = spec
    row.name:SetText(Macros.displayName(spec))
    local chain = Macros.chain(spec)
    for position, icon in ipairs(row.chain) do
        local entry = chain[position]
        icon.entry = entry
        icon:SetShown(entry ~= nil)
        if row.arrows[position] then
            row.arrows[position]:SetShown(entry ~= nil)
        end
        if entry and entry.kind == "spell" then
            addon.setIcon(icon, C_Spell.GetSpellTexture(entry.spell), "spell")
        elseif entry then
            local info = addon.savedItem(entry.role)
            addon.setIcon(icon, info and info.icon, info and info.color)
        end
    end

    local status = Macros.state(spec)
    row.status = status
    row.indicator:SetTexture(Macros.INDICATORS[STATE_TONE[status.state]])
    row.action:SetText(ACTION_LABELS[status.state])
    row.action:SetEnabled(not combat and status.state ~= "setup" and status.state ~= "blocked")
    row.remove:SetShown(isCustom(spec))
    row.remove:SetEnabled(not combat)
    row:Show()
end

-- Add-ability row -----------------------------------------------------------

local function createAddRow(width)
    local row = CreateFrame("Frame", nil, content)
    row:SetSize(width, ROW_HEIGHT)

    local plus = CreateFrame("Button", nil, row)
    plus:SetSize(22, 22)
    plus:SetPoint("LEFT", 8, 0)
    plus:SetNormalTexture(PLUS_ICON)
    plus:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")

    local label = CreateFrame("Button", nil, row)
    label:SetPoint("LEFT", plus, "RIGHT", 6, 0)
    label:SetSize(200, 22)
    local labelText = label:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    labelText:SetPoint("LEFT")
    labelText:SetText(L.ADD_ABILITY)
    label:SetFontString(labelText)

    local input = CreateFrame("EditBox", nil, row, "InputBoxTemplate")
    input:SetSize(220, 22)
    input:SetPoint("LEFT", plus, "RIGHT", 12, 0)
    input:SetAutoFocus(false)
    input:SetMaxLetters(100)
    input:Hide()

    local confirm = addon.createButton(row, L.ADD, 100, nil)
    confirm:SetPoint("LEFT", input, "RIGHT", 8, 0)
    confirm:Hide()

    local hint = row:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
    hint:SetPoint("LEFT", confirm, "RIGHT", 8, 0)
    hint:SetText(L.SPELL_INPUT_HINT)
    hint:Hide()

    local function setEditing(editing)
        label:SetShown(not editing)
        input:SetShown(editing)
        confirm:SetShown(editing)
        hint:SetShown(editing)
        if editing then
            input:SetText("")
            input:SetFocus()
        else
            input:ClearFocus()
        end
    end
    local function submit()
        if Macros.addAbility(input:GetText()) then
            setEditing(false)
        end
    end
    local function toggle()
        setEditing(not input:IsShown())
    end
    plus:SetScript("OnClick", toggle)
    label:SetScript("OnClick", toggle)
    confirm:SetScript("OnClick", submit)
    input:SetScript("OnEnterPressed", submit)
    input:SetScript("OnEscapePressed", function() setEditing(false) end)
    row.plus, row.label, row.confirm = plus, label, confirm
    return row
end

-- Window --------------------------------------------------------------------

local function build()
    local profile = addon.profile
    local cardsTop = -58
    local macrosTop = cardsTop - #profile.roles * CARD_HEIGHT - 8
    local listHeight = (VISIBLE_ROWS + 1) * ROW_HEIGHT

    menu = CreateFrame("Frame", "WeaponSwapForeverMenu", UIParent, "ButtonFrameTemplate")
    menu:SetSize(WIDTH, -macrosTop + 24 + listHeight + 70)
    menu:SetPoint("CENTER")
    menu:SetFrameStrata("DIALOG")
    menu:SetToplevel(true)
    menu:EnableMouse(true)
    menu:SetMovable(true)
    menu:SetClampedToScreen(true)
    ButtonFrameTemplate_HidePortrait(menu)
    menu.TitleContainer.TitleText:SetText(L.ADDON_NAME)
    tinsert(UISpecialFrames, menu:GetName())

    local drag = CreateFrame("Frame", nil, menu.TitleContainer)
    drag:SetPoint("TOPLEFT")
    drag:SetPoint("BOTTOMRIGHT", -32, 0)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() menu:StartMoving() end)
    drag:SetScript("OnDragStop", function() menu:StopMovingOrSizing() end)
    menu:HookScript("OnHide", menu.StopMovingOrSizing)

    local weaponsHeading = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    weaponsHeading:SetPoint("TOPLEFT", 20, -36)
    weaponsHeading:SetText(L.YOUR_WEAPONS)
    for index, role in ipairs(profile.roles) do
        cards[index] = createCard(index, role, cardsTop)
    end

    macrosHeading = menu:CreateFontString(nil, "OVERLAY", "GameFontNormal")
    macrosHeading:SetPoint("TOPLEFT", 20, macrosTop)
    macrosHeading:SetText(L.YOUR_MACROS)

    local scroll = CreateFrame("ScrollFrame", nil, menu, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 18, macrosTop - 22)
    scroll:SetSize(WIDTH - 36 - 22, listHeight)
    scroll.ScrollBar:Hide()
    scroll:HookScript("OnScrollRangeChanged", function(self, _, verticalRange)
        self.ScrollBar:SetShown(verticalRange > 0)
    end)
    content = CreateFrame("Frame", nil, scroll)
    content:SetWidth(WIDTH - 36 - 22)
    scroll:SetScrollChild(content)
    addRow = createAddRow(WIDTH - 36 - 22)

    footer = menu:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    footer:SetPoint("BOTTOMLEFT", 20, 34)
    footer:SetWidth(WIDTH - 40)
    footer:SetJustifyH("LEFT")
    footer:SetJustifyV("BOTTOM")
end

function addon.refreshMenu()
    if not menu or not menu:IsShown() then
        return
    end
    local combat = InCombatLockdown()
    for _, card in ipairs(cards) do
        refreshCard(card, combat)
    end
    local specs = addon.specs()
    for index, spec in ipairs(specs) do
        rows[index] = rows[index] or createRow(index, content:GetWidth())
        refreshRow(rows[index], spec, combat)
    end
    for index = #specs + 1, #rows do
        rows[index]:Hide()
    end
    addRow:ClearAllPoints()
    addRow:SetPoint("TOPLEFT", 0, -#specs * ROW_HEIGHT)
    addRow.plus:SetEnabled(not combat)
    addRow.label:SetEnabled(not combat)
    addRow.confirm:SetEnabled(not combat)
    content:SetHeight((#specs + 1) * ROW_HEIGHT)

    if combat then
        footer:SetText("|cffffd100" .. L.COMBAT_HINT .. "|r")
    else
        footer:SetText(addon.lastMessage or L.FOOTER_HINT)
    end
end

function addon.openMenu()
    if not addon.profile then
        addon.say(L.CLASS_SUPPORT)
        return
    end
    if not menu then
        build()
    end
    menu:Show()
    addon.refreshMenu()
end
