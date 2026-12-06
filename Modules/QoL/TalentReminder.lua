-- Modules/QoL/TalentReminder.lua
-- Shows a popup when entering an instance: "Do the talents fit?"
-- Only on a real entry, not on login or reload.

local L = AklimeModL or {}

local function GetDB()
    if AklimeModDB and AklimeModDB.talentReminder then return AklimeModDB.talentReminder end
    return {}
end

-- ============================================================
-- Open the talent window
-- ============================================================
local function OpenTalents()
    C_AddOns.LoadAddOn("Blizzard_PlayerSpells")
    if PlayerSpellsFrame then
        if PlayerSpellsFrame:IsShown() then
            HideUIPanel(PlayerSpellsFrame)
        else
            ShowUIPanel(PlayerSpellsFrame)
        end
    end
end

-- ============================================================
-- Popup
-- ============================================================
-- An own frame instead of StaticPopup. A dialog shown by an addon taints
-- Blizzard's popup list. Blizzard code that walks this list, like the guild
-- control window, is then blocked from calling protected functions.
local POPUP_NAME     = "AklimeMod_TalentReminderPopup"
local POPUP_WIDTH    = 340
local POPUP_OFFSET_Y = -135
local POPUP_PADDING  = 20
local BUTTON_WIDTH   = 140
local BUTTON_HEIGHT  = 24
local BUTTON_GAP     = 10

local popup = nil

local function CreateButton(parent, label, onClick)
    local button = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    button:SetSize(BUTTON_WIDTH, BUTTON_HEIGHT)
    button:SetText(label)
    button:SetScript("OnClick", onClick)
    return button
end

local function GetOrCreatePopup()
    if popup then return popup end

    local f = CreateFrame("Frame", POPUP_NAME, UIParent, "BackdropTemplate")
    f:SetWidth(POPUP_WIDTH)
    f:SetPoint("TOP", UIParent, "TOP", 0, POPUP_OFFSET_Y)
    f:SetFrameStrata("DIALOG")
    f:SetToplevel(true)
    f:EnableMouse(true)
    f:Hide()
    tinsert(UISpecialFrames, POPUP_NAME)

    f:SetBackdrop({
        bgFile   = "Interface\\DialogFrame\\UI-DialogBox-Background-Dark",
        edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Gold-Border",
        tile=true, tileSize=32, edgeSize=26,
        insets={left=8, right=8, top=8, bottom=8},
    })

    f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
    f.text:SetPoint("TOP", 0, -POPUP_PADDING)
    f.text:SetWidth(POPUP_WIDTH - 2 * POPUP_PADDING)

    local okButton = CreateButton(f, L["talent_popup_ok"], function() f:Hide() end)
    okButton:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -BUTTON_GAP / 2, POPUP_PADDING)

    local openButton = CreateButton(f, L["talent_popup_open"], function()
        f:Hide()
        OpenTalents()
    end)
    openButton:SetPoint("BOTTOMLEFT", f, "BOTTOM", BUTTON_GAP / 2, POPUP_PADDING)

    popup = f
    return f
end

local function ShowPopup(instanceName)
    local f = GetOrCreatePopup()
    f.text:SetFormattedText(L["talent_popup_text"], instanceName)
    f:SetHeight(f.text:GetStringHeight() + BUTTON_HEIGHT + 3 * POPUP_PADDING)
    f:Show()
    PlaySound(SOUNDKIT.IG_MAINMENU_OPEN)
end

local function HidePopup()
    if popup then popup:Hide() end
end

-- ============================================================
-- API
-- ============================================================
local M = {}
AklimeMod_TalentReminder = M

function M:IsEnabled() return GetDB().enabled == true end
function M:SetEnabled(v) GetDB().enabled = v and true or false end

-- ============================================================
-- Event
-- ============================================================
-- Housing zones report as instances, but talents do not matter there.
local HOUSING_INSTANCE_TYPES = {
    neighborhood = true, interior = true,
}

local function IsTalentRelevantInstance()
    local inInstance, instanceType = IsInInstance()
    return inInstance and not HOUSING_INSTANCE_TYPES[instanceType]
end

local wasInInstance = false

local eventFrame = CreateFrame("Frame")
eventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
eventFrame:SetScript("OnEvent", function(_, _, isLogin, isReload)
    local inInstance = IsTalentRelevantInstance()

    if not isLogin and not isReload and inInstance and not wasInInstance then
        if GetDB().enabled and not UnitIsDeadOrGhost("player") then
            local name = GetInstanceInfo() or L["talent_popup_instance"]
            ShowPopup(name)
        end
    end

    if not inInstance then
        HidePopup()
    end

    wasInInstance = inInstance
end)
