-- PartyFrame.lua
-- Dragonflight-inspired party frame skin for TBC 2.4.3
-- Hooks PartyMemberFrame1-4 and applies Dragonflight art.

local TEX    = "Interface\\Addons\\UnitFrames_TBC\\Textures\\"
local TEX_PF = TEX .. "Partyframe\\"

-- TBC power type numbers: 0=Mana, 1=Rage, 2=Focus, 3=Energy
local PARTY_POWER_TEX = {
    [0] = TEX_PF .. "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Mana",
    [1] = TEX_PF .. "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Rage",
    [2] = TEX_PF .. "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Focus",
    [3] = TEX_PF .. "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Energy",
}

local partyInitialized = false
local partySetupPending = false

-- ---------------------------------------------------------------
-- Per-member health bar texture update
-- ---------------------------------------------------------------
local function UpdatePartyHPBar(i)
    local bar = _G["PartyMemberFrame" .. i .. "HealthBar"]
    if not bar then return end
    bar:GetStatusBarTexture():SetTexture(TEX_PF .. "UI-HUD-UnitFrame-Party-PortraitOn-Bar-Health")
    bar:SetStatusBarColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------
-- Per-member mana bar texture update
-- ---------------------------------------------------------------
local function UpdatePartyManaBar(i)
    local bar = _G["PartyMemberFrame" .. i .. "ManaBar"]
    if not bar then return end
    local unit = "party" .. i
    if not UnitExists(unit) then return end
    local powerType = UnitPowerType(unit)
    local tex = PARTY_POWER_TEX[powerType] or PARTY_POWER_TEX[0]
    bar:GetStatusBarTexture():SetTexture(tex)
    bar:SetStatusBarColor(1, 1, 1, 1)
end

-- ---------------------------------------------------------------
-- Range alpha fade
-- ---------------------------------------------------------------
local function UpdatePartyRange(pf, i)
    local inRange, checkedRange = UnitInRange("party" .. i)
    if checkedRange and not inRange then
        pf:SetAlpha(0.55)
    else
        pf:SetAlpha(1.0)
    end
end

-- ---------------------------------------------------------------
-- Setup a single party member frame
-- ---------------------------------------------------------------
local function SetupPartyMember(i)
    local pf       = _G["PartyMemberFrame" .. i]
    if not pf then return end

    -- Frame size
    pf:SetSize(120, 53)
    pf:SetHitRectInsets(0, 0, 0, 12)

    -- ---- Hide default Blizzard textures ----
    local texture = _G["PartyMemberFrame" .. i .. "Texture"]
    if texture then texture:SetTexture(nil); texture:Hide() end

    local bg = _G["PartyMemberFrame" .. i .. "Background"]
    if bg then bg:Hide() end

    -- ---- Flash / combat indicator ----
    local flash = _G["PartyMemberFrame" .. i .. "Flash"]
    if flash then
        flash:SetSize(114, 47)
        flash:SetTexture(TEX_PF .. "uipartyframe")
        flash:SetTexCoord(0.480469, 0.925781, 0.453125, 0.636719)
        flash:ClearAllPoints()
        flash:SetPoint("TOPLEFT", pf, "TOPLEFT", 2, -2)
        flash:SetVertexColor(1, 0, 0, 1)
        flash:SetDrawLayer("ARTWORK", 5)
    end

    -- ---- Status background ----
    local status = _G["PartyMemberFrame" .. i .. "Status"]
    if status then
        status:SetSize(114, 47)
        status:SetTexture(TEX_PF .. "uipartyframe")
        status:SetTexCoord(0.00390625, 0.472656, 0.453125, 0.644531)
        status:ClearAllPoints()
        status:SetPoint("TOPLEFT", pf, "TOPLEFT", 1, -2)
        status:SetDrawLayer("ARTWORK", 5)
    end

    -- ---- Dragonflight border overlay ----
    if not pf.UFT_Border then
        local border = pf:CreateTexture("UFT_PartyBorder" .. i, "ARTWORK", nil, 3)
        border:SetSize(120, 49)
        border:SetTexture(TEX_PF .. "uipartyframe")
        border:SetTexCoord(0.480469, 0.949219, 0.222656, 0.414062)
        border:SetPoint("TOPLEFT", pf, "TOPLEFT", 1, -2)
        pf.UFT_Border = border
    end

    -- ---- Name text ----
    local name = _G["PartyMemberFrame" .. i .. "Name"]
    if name then
        name:ClearAllPoints()
        name:SetSize(100, 12)
        name:SetPoint("TOPLEFT", pf, "TOPLEFT", 46, -6)
    end

    -- ---- Health bar ----
    local healthBar = _G["PartyMemberFrame" .. i .. "HealthBar"]
    if healthBar then
        healthBar:ClearAllPoints()
        healthBar:SetSize(71, 10)
        healthBar:SetPoint("TOPLEFT", pf, "TOPLEFT", 44, -19)

        -- Custom text strings (party bars don't have them by default)
        if not healthBar.UFT_Text then
            local txt = healthBar:CreateFontString("UFT_PartyHPText" .. i, "OVERLAY", "TextStatusBarText")
            txt:SetPoint("CENTER", healthBar, "CENTER", 0, 0)
            txt:Hide()
            healthBar.UFT_Text = txt
        end

        -- Show health value on hover
        if not healthBar.UFT_HookDone then
            healthBar.UFT_HookDone = true
            healthBar:HookScript("OnEnter", function()
                local hp    = UnitHealth("party" .. i)
                local hpMax = UnitHealthMax("party" .. i)
                if hpMax > 0 then
                    healthBar.UFT_Text:SetText(hp .. " / " .. hpMax)
                    healthBar.UFT_Text:Show()
                end
            end)
            healthBar:HookScript("OnLeave", function()
                healthBar.UFT_Text:Hide()
            end)
            healthBar:HookScript("OnValueChanged", function()
                UpdatePartyHPBar(i)
            end)
            healthBar:HookScript("OnEvent", function(self, event)
                if event == "UNIT_MAXHEALTH" then UpdatePartyHPBar(i) end
            end)
        end

        UpdatePartyHPBar(i)
    end

    -- ---- Mana bar ----
    local manaBar = _G["PartyMemberFrame" .. i .. "ManaBar"]
    if manaBar then
        manaBar:ClearAllPoints()
        manaBar:SetSize(74, 7)
        manaBar:SetPoint("TOPLEFT", pf, "TOPLEFT", 41, -30)

        if not manaBar.UFT_HookDone then
            manaBar.UFT_HookDone = true
            -- Store a callback so UnitFrameManaBar_UpdateType can re-trigger us
            manaBar.UFT_UpdateFunc = function()
                UpdatePartyManaBar(i)
            end
        end

        UpdatePartyManaBar(i)
    end

    -- ---- Debuff position ----
    local debuff1 = _G["PartyMemberFrame" .. i .. "Debuff1"]
    if debuff1 then
        debuff1:ClearAllPoints()
        debuff1:SetPoint("TOPLEFT", pf, "TOPRIGHT", 0, -20)
    end

    -- ---- Range fade on update ----
    if not pf.UFT_RangeHooked then
        pf.UFT_RangeHooked = true
        pf:HookScript("OnUpdate", function(self, elapsed)
            self.UFT_RangeTimer = (self.UFT_RangeTimer or 0) + elapsed
            if self.UFT_RangeTimer >= 0.5 then
                self.UFT_RangeTimer = 0
                UpdatePartyRange(pf, i)
            end
        end)
        pf:HookScript("OnEvent", function(self, event)
            -- Re-hide the default texture on any event (Blizzard may reset it)
            local t = _G["PartyMemberFrame" .. i .. "Texture"]
            if t then t:SetTexture(nil); t:Hide() end
            UpdatePartyHPBar(i)
            UpdatePartyManaBar(i)
            UpdatePartyRange(pf, i)
        end)
    end

    -- ---- Small icon repositioning ----
    local leaderIcon = _G["PartyMemberFrame" .. i .. "LeaderIcon"]
    if leaderIcon then
        leaderIcon:ClearAllPoints()
        leaderIcon:SetPoint("BOTTOM", pf, "TOP", -10, -6)
    end

    local masterIcon = _G["PartyMemberFrame" .. i .. "MasterIcon"]
    if masterIcon then
        masterIcon:ClearAllPoints()
        masterIcon:SetPoint("BOTTOM", pf, "TOP", 6, -6)
    end

    local pvpIcon = _G["PartyMemberFrame" .. i .. "PVPIcon"]
    if pvpIcon then
        pvpIcon:ClearAllPoints()
        pvpIcon:SetPoint("CENTER", pf, "TOPLEFT", 7, -24)
    end

    local readyCheck = _G["PartyMemberFrame" .. i .. "ReadyCheck"]
    if readyCheck then
        readyCheck:ClearAllPoints()
        readyCheck:SetPoint("CENTER", _G["PartyMemberFrame" .. i .. "Portrait"] or pf, "CENTER", 0, -2)
    end

    local notPresent = _G["PartyMemberFrame" .. i .. "NotPresentIcon"]
    if notPresent then
        notPresent:ClearAllPoints()
        notPresent:SetPoint("LEFT", pf, "RIGHT", 2, -2)
    end
end

-- ---------------------------------------------------------------
-- Hook: re-apply mana bar texture after Blizzard power type change
-- ---------------------------------------------------------------
hooksecurefunc("UnitFrameManaBar_UpdateType", function(manaBar)
    if not partyInitialized then return end
    if manaBar and manaBar.UFT_UpdateFunc then
        manaBar.UFT_UpdateFunc()
    end
end)

-- ---------------------------------------------------------------
-- Event frame
-- ---------------------------------------------------------------
local partyEventFrame = CreateFrame("Frame")
partyEventFrame:RegisterEvent("PLAYER_ENTERING_WORLD")
partyEventFrame:RegisterEvent("GROUP_ROSTER_UPDATE")
partyEventFrame:SetScript("OnEvent", function(self, event)
    -- Defer to next frame so rapid GROUP_ROSTER_UPDATE bursts collapse into one pass
    if partySetupPending then return end
    partySetupPending = true
    self:SetScript("OnUpdate", function(self)
        self:SetScript("OnUpdate", nil)
        partySetupPending = false
        for i = 1, 4 do
            SetupPartyMember(i)
        end
        partyInitialized = true
    end)
end)
