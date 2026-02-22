local NP = {}
NamePlates_TBC = NP

local NPSetup = CreateFrame("FRAME", "NPSetup")
NPSetup:RegisterEvent("PLAYER_LOGIN")
NPSetup:SetScript(
    "OnEvent",
    function(self, event, ...)
        if event == "PLAYER_LOGIN" then
            NPTBC = NPTBC or {}

            SLASH_NPTBC1 = "/nptbc"
            SLASH_NPTBC2 = "/nameplates_tbc"
            SlashCmdList["NPTBC"] = function(msg)
                NP:SlashHandler(msg)
            end

            NP:InitSettings()
        end
    end
)

function NP:InitSettings()
    NPTBC = NPTBC or {}
    if NPTBC["BARWIDTH"] == nil then
        NPTBC["BARWIDTH"] = 140
    end

    if NPTBC["BARHEIGHT"] == nil then
        NPTBC["BARHEIGHT"] = 14
    end

    if NPTBC["SHOWLEVEL"] == nil then
        NPTBC["SHOWLEVEL"] = true
    end

    if NPTBC["POWERBAR"] == nil then
        NPTBC["POWERBAR"] = true
    end

    if NPTBC["CASTBAR"] == nil then
        NPTBC["CASTBAR"] = true
    end

    if NPTBC["TARGETARROWS"] == nil then
        NPTBC["TARGETARROWS"] = false
    end

    NPTBC["MAXDEBUFFS"] = NPTBC["MAXDEBUFFS"] or 5
    NPTBC["FONTSIZE"] = NPTBC["FONTSIZE"] or 2
end

function NP:SlashHandler(msg)
    msg = string.lower(msg or "")
    local args = {}
    for w in string.gmatch(msg, "%S+") do
        tinsert(args, w)
    end
    local cmd = args[1] or ""
    local val = args[2]

    if cmd == "status" then
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00========== NamePlates_TBC Status ==========|r")
        DEFAULT_CHAT_FRAME:AddMessage("Version: 5.0.0")
        DEFAULT_CHAT_FRAME:AddMessage("Bar Width: " .. NPTBC["BARWIDTH"])
        DEFAULT_CHAT_FRAME:AddMessage("Bar Height: " .. NPTBC["BARHEIGHT"])
        DEFAULT_CHAT_FRAME:AddMessage("Font Size: " .. NPTBC["FONTSIZE"])
        DEFAULT_CHAT_FRAME:AddMessage("Show Level: " .. tostring(NPTBC["SHOWLEVEL"]))
        DEFAULT_CHAT_FRAME:AddMessage("Power Bar: " .. tostring(NPTBC["POWERBAR"]))
        DEFAULT_CHAT_FRAME:AddMessage("Cast Bar: " .. tostring(NPTBC["CASTBAR"]))
        DEFAULT_CHAT_FRAME:AddMessage("Target Arrows: " .. tostring(NPTBC["TARGETARROWS"]))
        DEFAULT_CHAT_FRAME:AddMessage("Max Debuffs: " .. NPTBC["MAXDEBUFFS"])
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00==========================================|r")

    elseif cmd == "width" and val then
        local n = tonumber(val)
        if n and n >= 80 and n <= 240 then
            NPTBC["BARWIDTH"] = n
            for i, v in ipairs(NP:WidthBars()) do
                v:SetWidth(n)
            end
            for i, plate in ipairs(C_NamePlate.GetNamePlates()) do
                NP:SetName(plate, plate.namePlateUnitToken)
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Bar width set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Width must be 80-240")
        end

    elseif cmd == "height" and val then
        local n = tonumber(val)
        if n and n >= 3 and n <= 20 then
            NPTBC["BARHEIGHT"] = n
            for i, v in ipairs(NP:HeightBars()) do
                v:SetHeight(n)
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Bar height set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Height must be 3-20")
        end

    elseif cmd == "fontsize" and val then
        local n = tonumber(val)
        if n and n >= 1 and n <= 10 then
            NPTBC["FONTSIZE"] = n
            NP:UpdateFontObjects(n)
            for i, plate in ipairs(C_NamePlate.GetNamePlates()) do
                NP:SetName(plate, plate.namePlateUnitToken)
            end
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Font size set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Font size must be 1-10")
        end

    elseif cmd == "debuffs" and val then
        local n = tonumber(val)
        if n and n >= 1 and n <= 9 then
            NPTBC["MAXDEBUFFS"] = n
            DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Max debuffs set to " .. n)
        else
            DEFAULT_CHAT_FRAME:AddMessage("|cffFF0000[NamePlates_TBC]|r Debuffs must be 1-9")
        end

    elseif cmd == "level" then
        NPTBC["SHOWLEVEL"] = not NPTBC["SHOWLEVEL"]
        for i, plate in ipairs(C_NamePlate.GetNamePlates()) do
            NP:SetName(plate, plate.namePlateUnitToken)
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Show level: " .. tostring(NPTBC["SHOWLEVEL"]))

    elseif cmd == "power" then
        NPTBC["POWERBAR"] = not NPTBC["POWERBAR"]
        for i, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if NPTBC["POWERBAR"] then
                NP:ShowPowerBar(plate)
                NP:UpdatePower(plate, plate.MINA_CB.unit)
            else
                NP:HidePowerBar(plate)
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Power bar: " .. tostring(NPTBC["POWERBAR"]))

    elseif cmd == "cast" then
        NPTBC["CASTBAR"] = not NPTBC["CASTBAR"]
        for i, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if NPTBC["CASTBAR"] then
                NP:ShowCastBar(plate)
            else
                NP:HideCastBar(plate)
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Cast bar: " .. tostring(NPTBC["CASTBAR"]))

    elseif cmd == "arrows" then
        NPTBC["TARGETARROWS"] = not NPTBC["TARGETARROWS"]
        for i, plate in ipairs(C_NamePlate.GetNamePlates()) do
            if plate and plate.MINA_TARGET then
                if not NPTBC["TARGETARROWS"] then
                    plate.MINA_TARGET.IconL:Hide()
                    plate.MINA_TARGET.IconR:Hide()
                else
                    if plate.MINA_TARGET:IsShown() then
                        plate.MINA_TARGET.IconL:Show()
                        plate.MINA_TARGET.IconR:Show()
                    end
                end
            end
        end
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00[NamePlates_TBC]|r Target arrows: " .. tostring(NPTBC["TARGETARROWS"]))

    elseif cmd == "reload" then
        ReloadUI()

    else
        DEFAULT_CHAT_FRAME:AddMessage("|cff00FF00NamePlates_TBC v5.0.0 Commands:|r")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc status - Show current settings")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc width <80-240> - Set bar width")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc height <3-20> - Set bar height")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc fontsize <1-10> - Set font size")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc debuffs <1-9> - Set max debuffs")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc level - Toggle level display")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc power - Toggle power bar")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc cast - Toggle cast bar")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc arrows - Toggle target arrows")
        DEFAULT_CHAT_FRAME:AddMessage("/nptbc reload - Reload UI")
    end
end
