local _, addon = ...
local L = addon.VALUES

local Prompt = {}
addon.Prompt = Prompt

local MAIN_HAND, OFF_HAND = addon.MAIN_HAND, addon.OFF_HAND
local WIDTH = 440
local frame

local function isKnownWeapon(itemID)
    for key, saved in pairs(addon.db.weapons) do
        if key ~= "shield" and saved == itemID then
            return true
        end
    end
    return false
end

local function previewFor(roleKey)
    local proposal = Prompt.active
    local shield = roleKey == "defense" and proposal.shield or nil
    return addon.Macros.previewText(roleKey, proposal.id, shield)
end

-- Fixed height for the tallest preview, so buttons don't move while hovering.
local function resize(options)
    local tallest = 0
    for _, key in ipairs(options) do
        frame.list:SetText(previewFor(key))
        tallest = math.max(tallest, frame.list:GetStringHeight() or 0)
    end
    frame:SetHeight(176 + tallest + 24 + 56 + #options * 26)
end

local function setPreview(roleKey)
    local proposal = Prompt.active
    if not proposal then
        return
    end
    local old = addon.savedItem(roleKey)
    addon.setIcon(frame.oldIcon, old and old.icon, old and old.color)
    frame.oldIcon.info = old
    frame.oldName:SetText(old and addon.coloredName(old) or L.NONE_SAVED)
    local role = addon.findRole(roleKey)
    frame.oldLabel:SetText(L.PROMPT_CURRENT:format(role.label))
    frame.list:SetText(previewFor(roleKey))
end

local function accept(roleKey)
    local proposal = Prompt.active
    if not proposal then
        return
    end
    if InCombatLockdown() then
        addon.say(L.COMBAT_CONFIRM)
        return
    end
    if GetInventoryItemID("player", proposal.slot) ~= proposal.id
        or (roleKey == "defense" and GetInventoryItemID("player", OFF_HAND) ~= proposal.shield) then
        addon.say(L.EQUIPMENT_CHANGED)
        Prompt.close()
        return
    end
    Prompt.close()
    addon.saveEquipped(roleKey, proposal.slot)
end

local function build()
    frame = CreateFrame("Frame", "WeaponSwapForeverPrompt", UIParent, "ButtonFrameTemplate")
    frame:SetSize(WIDTH, 300)
    frame:SetPoint("TOP", 0, -140)
    frame:SetFrameStrata("DIALOG")
    frame:SetToplevel(true)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:SetClampedToScreen(true)
    ButtonFrameTemplate_HidePortrait(frame)
    frame.TitleContainer.TitleText:SetText(L.ADDON_NAME)
    tinsert(UISpecialFrames, frame:GetName())
    frame:SetScript("OnHide", function(self)
        self:StopMovingOrSizing()
        Prompt.active = nil
    end)

    local drag = CreateFrame("Frame", nil, frame.TitleContainer)
    drag:SetPoint("TOPLEFT")
    drag:SetPoint("BOTTOMRIGHT", -32, 0)
    drag:EnableMouse(true)
    drag:RegisterForDrag("LeftButton")
    drag:SetScript("OnDragStart", function() frame:StartMoving() end)
    drag:SetScript("OnDragStop", function() frame:StopMovingOrSizing() end)

    frame.question = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    frame.question:SetPoint("TOP", 0, -36)
    frame.question:SetWidth(WIDTH - 40)

    local function itemSlot(x)
        local icon = addon.createIcon(frame, 44)
        icon:SetPoint("TOP", x, -64)
        icon:SetScript("OnEnter", function(self)
            if self.info then
                addon.showItemTooltip(self, self.info)
            end
        end)
        icon:SetScript("OnLeave", GameTooltip_Hide)
        local name = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
        name:SetPoint("TOP", icon, "BOTTOM", 0, -4)
        name:SetWidth(170)
        local label = frame:CreateFontString(nil, "OVERLAY", "GameFontDisableSmall")
        label:SetPoint("TOP", name, "BOTTOM", 0, -2)
        label:SetWidth(170)
        return icon, name, label
    end
    frame.oldIcon, frame.oldName, frame.oldLabel = itemSlot(-100)
    frame.newIcon, frame.newName, frame.newLabel = itemSlot(100)
    frame.newLabel:SetText(L.PROMPT_NEW)

    local arrow = frame:CreateFontString(nil, "OVERLAY", "GameFontNormalHuge")
    arrow:SetPoint("TOP", 0, -72)
    arrow:SetText(">")

    frame.list = frame:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
    frame.list:SetPoint("TOPLEFT", 24, -176)
    frame.list:SetWidth(WIDTH - 48)
    frame.list:SetJustifyH("LEFT")
    frame.list:SetSpacing(3)

    frame.choices = {}
    for index = 1, 2 do
        local button = addon.createButton(frame, "", 150, function(self)
            accept(self.roleKey)
        end)
        button:SetScript("OnEnter", function(self) setPreview(self.roleKey) end)
        button:SetScript("OnLeave", function()
            local proposal = Prompt.active
            if proposal then
                setPreview(proposal.options[1])
            end
        end)
        frame.choices[index] = button
    end

    local later = addon.createButton(frame, L.NOT_NOW, 120, Prompt.close)
    later:SetPoint("BOTTOMRIGHT", -16, 30)
    frame.later = later

    local open = addon.createButton(frame, L.OPEN_WINDOW, 120, function()
        Prompt.close()
        addon.openMenu()
    end)
    open:SetPoint("BOTTOMLEFT", 16, 30)
end

local function show(proposal)
    Prompt.close()
    if not frame then
        build()
    end
    Prompt.active = proposal
    local new = addon.itemInfo(proposal.id, GetInventoryItemLink("player", proposal.slot))
    addon.setIcon(frame.newIcon, new.icon, new.color)
    frame.newIcon.info = new
    frame.newName:SetText(addon.coloredName(new))
    frame.question:SetText(L.PROMPT_QUESTION:format(addon.coloredName(new)))

    local previous
    for index, button in ipairs(frame.choices) do
        local key = proposal.options[index]
        button:SetShown(key ~= nil)
        if key then
            local role = addon.findRole(key)
            button.roleKey = key
            button:SetText(role.choice)
            button:ClearAllPoints()
            if previous then
                button:SetPoint("BOTTOMRIGHT", previous, "TOPRIGHT", 0, 4)
            else
                button:SetPoint("BOTTOMRIGHT", frame.later, "TOPRIGHT", 0, 6)
            end
            previous = button
        end
    end
    resize(proposal.options)
    setPreview(proposal.options[1])
    frame:Show()
end

function Prompt.close()
    Prompt.active = nil
    if frame and frame:IsShown() then
        frame:Hide()
    end
end

-- Offers to save a newly equipped, not yet saved weapon or shield.
function Prompt.check(main, off, mainChanged, offChanged)
    local db = addon.db
    local warrior = addon.profile.returnRole == nil
    local shieldEquipped = warrior and off and addon.equipmentType(off) == "INVTYPE_SHIELD"

    local info = mainChanged and main and not isKnownWeapon(main) and addon.itemInfo(main)
    if info and info.class == Enum.ItemClass.Weapon and info.subclass ~= Enum.ItemWeaponSubclass.Fishingpole then
        local options
        if warrior then
            local canDefend = shieldEquipped and info.location ~= "INVTYPE_2HWEAPON"
            options = canDefend and { "offense", "defense" } or { "offense" }
            show({ slot = MAIN_HAND, id = main, shield = canDefend and off or nil, options = options })
        else
            local dagger = info.subclass == Enum.ItemWeaponSubclass.Dagger
            show({ slot = MAIN_HAND, id = main, options = dagger and { "dagger", "main" } or { "main" } })
        end
        return
    end

    if Prompt.active or not offChanged or not off then
        return
    end
    if warrior then
        if shieldEquipped and off ~= db.weapons.shield then
            show({ slot = OFF_HAND, id = off, options = { "shield" } })
        end
    elseif not isKnownWeapon(off) then
        local location, class, subclass = addon.equipmentType(off)
        if class == Enum.ItemClass.Weapon and subclass == Enum.ItemWeaponSubclass.Dagger
            and location == "INVTYPE_WEAPON" then
            show({ slot = OFF_HAND, id = off, options = { "dagger" } })
        end
    end
end
